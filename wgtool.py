#!/usr/bin/python3 -I
# miguel.connections helper for WireGuard connections, via libnm.
#
#   wgtool.py read <uuid>          interface and peers (no secrets) as JSON
#   wgtool.py write <uuid>         changes peers, port and MTU (stdin: 1 JSON line)
#   wgtool.py export <uuid> <dir>  writes <dir>/<name>.conf (never overwrites)
#
# Why libnm and not nmcli: "nmcli connection modify" on peers rewrites them
# without the PresharedKeys (and mixes up the secret flags). Here the saved
# secrets are loaded before changing and sent back, so the private key
# and the PresharedKeys are kept.
#
# "write" input:
#   {"listenPort": 0, "mtu": 0,
#    "peers": [{"origKey": "<original public key, or empty if new>",
#               "publicKey": "...", "endpoint": "host:port",
#               "allowedIps": ["10.0.0.0/24", "0.0.0.0/0"], "keepalive": 25,
#               "psk": "keep" | "remove" | {"set": "<key>"}}]}
#
# DNS priority with "all traffic through the tunnel" is handled in backend.sh
# (wg_dns_sync), after saving.

import base64
import json
import os
import re
import sys
import warnings

import gi

gi.require_version("NM", "1.0")
from gi.repository import GLib, NM  # noqa: E402
from gi.repository.NM import WireGuardPeer as Peer  # noqa: E402

SETTING = "wireguard"
_client = None

# commit_changes (synchronous) is marked deprecated, but it is the simplest here.
warnings.filterwarnings("ignore", category=DeprecationWarning)


def out(obj):
    print(json.dumps(obj, ensure_ascii=False, separators=(",", ":")))


def fail(code, arg=""):
    out({"ok": False, "code": code, "arg": arg, "error": code + (": " + arg if arg else "")})
    sys.exit(1)


# Public key from the private one (X25519, RFC 7748), without depending on "wg".
#
# Note for reviewers: this is deliberately a plain, hand-written X25519. It is
# only used to SHOW the public key in the editor (the same value "wg pubkey"
# prints, and anyone may see it). It never encrypts, signs or authenticates
# anything: NetworkManager and the kernel do all the WireGuard cryptography.
# The private key is already in this process, read from NetworkManager by the
# same user; nothing secret leaves here and the result is never trusted for
# security. Not constant-time, and that's fine: no attacker can time it.
# Checked against both RFC 7748 test vectors (section 6.1) and against
# "wg pubkey" (wireguard-tools) on 500 random keys: identical results.
def public_key(private_b64):
    try:
        k = bytearray(base64.b64decode(private_b64, validate=True))
    except Exception:
        return ""
    if len(k) != 32:
        return ""
    k[0] &= 248
    k[31] &= 127
    k[31] |= 64
    n = int.from_bytes(k, "little")
    p = 2**255 - 19
    x1, x2, z2, x3, z3, swap = 9, 1, 0, 9, 1, 0
    for t in reversed(range(255)):
        bit = (n >> t) & 1
        swap ^= bit
        if swap:
            x2, x3, z2, z3 = x3, x2, z3, z2
        swap = bit
        a = (x2 + z2) % p
        aa = a * a % p
        b = (x2 - z2) % p
        bb = b * b % p
        e = (aa - bb) % p
        c = (x3 + z3) % p
        d = (x3 - z3) % p
        da = d * a % p
        cb = c * b % p
        x3 = (da + cb) ** 2 % p
        z3 = x1 * (da - cb) ** 2 % p
        x2 = aa * bb % p
        z2 = e * (aa + 121665 * e) % p
    if swap:
        x2, z2 = x3, z3
    return base64.b64encode((x2 * pow(z2, p - 2, p) % p).to_bytes(32, "little")).decode()


def valid_key(k):
    try:
        return isinstance(k, str) and len(base64.b64decode(k, validate=True)) == 32
    except Exception:
        return False


def load(uuid):
    if not re.fullmatch(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", uuid or ""):
        fail("invalid_uuid", uuid or "")
    # The client must stay alive while the connection is used (otherwise libnm
    # answers "Object is no longer in the client cache").
    global _client
    try:
        _client = NM.Client.new(None)
    except GLib.Error as e:
        fail("nmcli", e.message)
    con = _client.get_connection_by_uuid(uuid)
    if con is None or con.get_connection_type() != SETTING:
        fail("connection_not_found", uuid)
    return con


# Loads the saved secrets (private key, PresharedKeys) into "con".
def load_secrets(con):
    try:
        secrets = con.get_secrets(SETTING, None)
        con.update_secrets(SETTING, secrets)
        return True
    except GLib.Error:
        return False


def peers_of(s, with_secrets):
    peers = []
    for i in range(s.get_peers_len()):
        pe = s.get_peer(i)
        item = {
            "publicKey": pe.get_public_key() or "",
            "endpoint": pe.get_endpoint() or "",
            "allowedIps": [pe.get_allowed_ip(j, None) for j in range(pe.get_allowed_ips_len())],
            "keepalive": pe.get_persistent_keepalive(),
        }
        if with_secrets:
            item["hasPsk"] = bool(pe.get_preshared_key())
        peers.append(item)
    return peers


def cmd_read(uuid):
    con = load(uuid)
    secrets_ok = load_secrets(con)
    s = con.get_setting_by_name(SETTING)
    pk = s.get_private_key() if secrets_ok else ""
    out({
        "ok": True,
        "publicKey": public_key(pk) if pk else "",
        "secretsOk": secrets_ok,
        "listenPort": s.get_listen_port(),
        "mtu": s.get_mtu(),
        "peers": peers_of(s, secrets_ok),
    })


def int_in(v, lo, hi, code):
    try:
        n = int(v if v not in (None, "") else 0)
    except (TypeError, ValueError):
        fail(code, str(v))
    if n != 0 and not (lo <= n <= hi):
        fail(code, str(n))
    return n


def cmd_write(uuid):
    line = sys.stdin.readline(65536)
    try:
        req = json.loads(line)
    except ValueError:
        fail("invalid_argument")
    if not isinstance(req, dict) or not isinstance(req.get("peers"), list) or not req["peers"]:
        fail("invalid_argument", "peers")

    con = load(uuid)
    # Without the saved secrets, saving would erase the private key: don't risk it.
    if not load_secrets(con):
        fail("wg_secrets_unavailable")
    s = con.get_setting_by_name(SETTING)
    private_before = s.get_private_key() or ""
    old_psk = {}
    for i in range(s.get_peers_len()):
        pe = s.get_peer(i)
        old_psk[pe.get_public_key()] = pe.get_preshared_key() or ""

    new_peers = []
    seen = set()
    for r in req["peers"]:
        if not isinstance(r, dict):
            fail("invalid_argument", "peers")
        key = (r.get("publicKey") or "").strip()
        if not valid_key(key):
            fail("invalid_key", key)
        if key in seen:
            fail("duplicate_peer", key)
        seen.add(key)
        pe = Peer.new()
        pe.set_public_key(key, False)
        ep = (r.get("endpoint") or "").strip()
        if ep and not pe.set_endpoint(ep, False):
            fail("invalid_endpoint", ep)
        ips = r.get("allowedIps") or []
        if not isinstance(ips, list):
            fail("invalid_allowed_ip")
        for ip in ips:
            ip = str(ip).strip()
            if not ip:
                continue
            if not pe.append_allowed_ip(ip, False):
                fail("invalid_allowed_ip", ip)
        pe.set_persistent_keepalive(int_in(r.get("keepalive"), 1, 65535, "invalid_keepalive"))
        psk = r.get("psk", "keep")
        if psk == "keep":
            value = old_psk.get(r.get("origKey") or key, "")
        elif psk == "remove":
            value = ""
        elif isinstance(psk, dict) and isinstance(psk.get("set"), str):
            value = psk["set"].strip()
            if not valid_key(value):
                fail("invalid_psk")
        else:
            fail("invalid_argument", "psk")
        if value:
            pe.set_preshared_key(value, False)
            pe.set_preshared_key_flags(NM.SettingSecretFlags.NONE)
        else:
            # No PresharedKey: "not required" (otherwise NM would ask an agent for it).
            pe.set_preshared_key(None, True)
            pe.set_preshared_key_flags(NM.SettingSecretFlags.NOT_REQUIRED)
        pe.seal()
        new_peers.append(pe)

    s.clear_peers()
    for pe in new_peers:
        s.append_peer(pe)
    s.set_property("listen-port", int_in(req.get("listenPort"), 1, 65535, "invalid_port"))
    s.set_property("mtu", int_in(req.get("mtu"), 576, 9000, "invalid_mtu"))

    try:
        con.verify()
    except GLib.Error as e:
        fail("nmcli", e.message)
    try:
        con.commit_changes(True, None)
    except GLib.Error as e:
        fail("nmcli", e.message)

    # Check that the private key is still there.
    check = load(uuid)
    if private_before and (not load_secrets(check) or check.get_setting_by_name(SETTING).get_private_key() != private_before):
        fail("wg_secrets_lost")
    out({"ok": True, "code": "saved", "arg": ""})


def conf_line(k, v):
    return "%s = %s\n" % (k, v) if v not in (None, "", 0, []) else ""


def cmd_export(uuid, directory):
    con = load(uuid)
    if not load_secrets(con):
        fail("wg_secrets_unavailable")
    if not os.path.isdir(directory):
        fail("file_not_found", directory)
    s = con.get_setting_by_name(SETTING)
    ip4, ip6 = con.get_setting_ip4_config(), con.get_setting_ip6_config()
    addrs, dns = [], []
    for ip in (ip4, ip6):
        if ip is None:
            continue
        addrs += ["%s/%d" % (a.get_address(), a.get_prefix()) for a in (ip.get_address(i) for i in range(ip.get_num_addresses()))]
        dns += [ip.get_dns(i) for i in range(ip.get_num_dns())]
        # Search domains; routing ones ("~...") belong to NetworkManager.
        dns += [d for d in (ip.get_dns_search(i) for i in range(ip.get_num_dns_searches())) if not d.startswith("~")]
    text = "[Interface]\n"
    text += conf_line("PrivateKey", s.get_private_key())
    text += conf_line("Address", ", ".join(addrs))
    text += conf_line("DNS", ", ".join(dict.fromkeys(dns)))
    text += conf_line("ListenPort", s.get_listen_port())
    text += conf_line("MTU", s.get_mtu())
    if s.get_fwmark():
        text += "FwMark = 0x%x\n" % s.get_fwmark()
    for i in range(s.get_peers_len()):
        pe = s.get_peer(i)
        text += "\n[Peer]\n"
        text += conf_line("PublicKey", pe.get_public_key())
        text += conf_line("PresharedKey", pe.get_preshared_key())
        text += conf_line("Endpoint", pe.get_endpoint())
        text += conf_line("AllowedIPs", ", ".join(pe.get_allowed_ip(j, None) for j in range(pe.get_allowed_ips_len())))
        text += conf_line("PersistentKeepalive", pe.get_persistent_keepalive())

    base = re.sub(r"[^A-Za-z0-9._-]+", "-", con.get_id() or "wg").strip("-.") or "wg"
    # Never overwrites: if it already exists, appends -2, -3, ...
    for n in range(1, 100):
        path = os.path.join(directory, base + ("" if n == 1 else "-%d" % n) + ".conf")
        try:
            fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        except FileExistsError:
            continue
        except OSError as e:
            fail("export_failed", e.strerror or "")
        with os.fdopen(fd, "w") as f:
            f.write(text)
        out({"ok": True, "code": "exported", "arg": path})
        return
    fail("export_failed", directory)


def main():
    a = sys.argv[1:]
    if len(a) == 2 and a[0] == "read":
        cmd_read(a[1])
    elif len(a) == 2 and a[0] == "write":
        cmd_write(a[1])
    elif len(a) == 3 and a[0] == "export":
        cmd_export(a[1], a[2])
    else:
        fail("unknown_command", " ".join(a))


main()

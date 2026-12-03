#!/usr/bin/python3 -I
# miguel.connections helper for OpenVPN connections.
#
#   ovpntool.py export <uuid> <dir>   writes <dir>/<name>.ovpn (never overwrites)
#   ovpntool.py secret <uuid> <key>   saves a secret or stops saving it
#                                     (password, cert-pass, http-proxy-password);
#                                     stdin: 1 JSON line {"save": true|false, "value": "..."}
#
# Secrets go through libnm (never on the command line) and the connection's other
# saved secrets are kept ("nmcli ... vpn.secrets" replaced them all).
#
# Export starts from "nmcli connection export" and makes the file portable:
#  - certificates and keys go inside the file (<ca>, <cert>, <key>,
#    <tls-auth> + key-direction, <tls-crypt>...), instead of local paths;
#  - drops lines that only make sense to NetworkManager (user/group nm-openvpn,
#    script-security 2);
#  - adds directives the export leaves out (e.g. "auth SHA1").
# Username and password never go into the file ("auth-user-pass" stays).

import json
import os
import re
import shlex
import stat
import subprocess
import sys
import tempfile
import warnings

import gi

gi.require_version("NM", "1.0")
from gi.repository import GLib, NM  # noqa: E402

_client = None

# commit_changes (synchronous) is marked deprecated, but it is the simplest here.
warnings.filterwarnings("ignore", category=DeprecationWarning)

# Directives with a file that can go inside the .ovpn.
INLINE = {"ca", "cert", "key", "tls-auth", "tls-crypt", "tls-crypt-v2", "extra-certs", "crl-verify"}
# Lines that only make sense with NetworkManager.
DROP = {("user", "nm-openvpn"), ("group", "nm-openvpn"), ("script-security", "2")}
# NetworkManager vpn.data -> OpenVPN directive, for the ones the export doesn't write.
EXTRA = {"auth": "auth", "cipher": "cipher", "tls-version-min": "tls-version-min"}


def out(obj):
    print(json.dumps(obj, ensure_ascii=False, separators=(",", ":")))


def fail(code, arg=""):
    out({"ok": False, "code": code, "arg": arg, "error": code + (": " + arg if arg else "")})
    sys.exit(1)


def load(uuid):
    global _client
    if not re.fullmatch(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", uuid or ""):
        fail("invalid_uuid", uuid or "")
    try:
        _client = NM.Client.new(None)
    except GLib.Error as e:
        fail("nmcli", e.message)
    con = _client.get_connection_by_uuid(uuid)
    vpn = con.get_setting_vpn() if con else None
    if vpn is None or not (vpn.get_service_type() or "").endswith("openvpn"):
        fail("connection_not_found", uuid)
    return con, vpn


# Certificates and keys are small: anything bigger, or anything that isn't a
# regular file (a FIFO, a device, a directory), is not read.
MAX_FILE = 1024 * 1024
# Deadline for "nmcli connection export".
EXPORT_TIMEOUT = 30


def read_small_file(path):
    """The text of a regular file of at most MAX_FILE bytes, or None."""
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_NOCTTY)
    except OSError:
        return None
    try:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode) or st.st_size > MAX_FILE:
            return None
        data = os.read(fd, MAX_FILE + 1)
        if len(data) > MAX_FILE:
            return None
        return data.decode("utf-8")
    except (OSError, UnicodeDecodeError):
        return None
    finally:
        os.close(fd)


def inline_block(tag, path):
    text = read_small_file(path)
    if text is None:
        return None
    return "<%s>\n%s\n</%s>\n" % (tag, text.strip("\n"), tag)


def cmd_export(uuid, directory):
    con, vpn = load(uuid)
    if not os.path.isdir(directory):
        fail("file_not_found", directory)
    with tempfile.TemporaryDirectory() as tmp:
        raw = os.path.join(tmp, "export.ovpn")
        try:
            r = subprocess.run(["nmcli", "connection", "export", uuid, raw], check=False, stdin=subprocess.DEVNULL,
                               capture_output=True, text=True, errors="replace", timeout=EXPORT_TIMEOUT)
        except subprocess.TimeoutExpired:
            fail("export_failed", "nmcli: timeout")
        err = (r.stderr or "")[-4096:].strip()
        if r.returncode != 0 or not os.path.exists(raw):
            fail("export_failed", err.splitlines()[-1] if err else "")
        text = read_small_file(raw)
        if text is None:
            fail("export_failed", "")
        lines = text.splitlines()

    head, blocks, seen = [], [], set()
    for line in lines:
        try:
            parts = shlex.split(line)
        except ValueError:
            parts = line.split()
        if not parts:
            continue
        kw = parts[0]
        seen.add(kw)
        if tuple(parts[:2]) in DROP:
            continue
        if kw in INLINE and len(parts) >= 2:
            block = inline_block(kw, parts[1])
            if block is not None:
                blocks.append(block)
                if kw == "tls-auth" and len(parts) >= 3:
                    head.append("key-direction %s" % parts[2])
                continue
        head.append(line)
    for key, directive in EXTRA.items():
        value = vpn.get_data_item(key)
        if value and directive not in seen:
            head.append("%s %s" % (directive, value))

    text = "\n".join(head) + "\n" + ("\n" + "".join(blocks) if blocks else "")
    base = re.sub(r"[^A-Za-z0-9._-]+", "-", con.get_id() or "vpn").strip("-.") or "vpn"
    # Never overwrites: if it already exists, appends -2, -3, ...
    for n in range(1, 100):
        path = os.path.join(directory, base + ("" if n == 1 else "-%d" % n) + ".ovpn")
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


SECRETS = {"password", "cert-pass", "http-proxy-password"}


def cmd_secret(uuid, key):
    if key not in SECRETS:
        fail("not_editable", key)
    try:
        req = json.loads(sys.stdin.readline(65536))
    except ValueError:
        fail("invalid_argument")
    if not isinstance(req, dict):
        fail("invalid_argument")
    save = req.get("save") is True
    value = req.get("value") if save else ""
    if save and (not isinstance(value, str) or value == "" or "\n" in value):
        fail("invalid_argument", "value")
    con, vpn = load(uuid)
    # Load the secrets already saved, so they aren't lost when saving.
    try:
        con.update_secrets("vpn", con.get_secrets("vpn", None))
    except GLib.Error:
        pass
    vpn = con.get_setting_vpn()
    if save:
        vpn.add_secret(key, value)
        vpn.add_data_item(key + "-flags", "0")
    else:
        vpn.remove_secret(key)
        vpn.add_data_item(key + "-flags", "2")
    try:
        con.commit_changes(True, None)
    except GLib.Error as e:
        fail("save_failed", e.message)
    out({"ok": True, "code": "saved", "arg": ""})


def main():
    a = sys.argv[1:]
    if len(a) == 3 and a[0] == "export":
        cmd_export(a[1], a[2])
    elif len(a) == 3 and a[0] == "secret":
        cmd_secret(a[1], a[2])
    else:
        fail("unknown_command", " ".join(a))


main()

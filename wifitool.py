#!/usr/bin/python3 -I
# miguel.connections helper for Wi-Fi connection secrets.
#
#   wifitool.py secrets <uuid>   saves Wi-Fi secrets; stdin: 1 JSON line with
#                                the ones that change: {"psk": "...", "password": "...",
#                                "keypass": "..."} (password and keypass: 802.1X)
#
# Secrets go through libnm (never on the command line) and the connection's other
# saved secrets are kept.

import json
import re
import sys
import warnings

import gi

gi.require_version("NM", "1.0")
from gi.repository import GLib, NM  # noqa: E402

# commit_changes (synchronous) is marked deprecated, but it is the simplest here.
warnings.filterwarnings("ignore", category=DeprecationWarning)

# Request key -> (setting, property, flags property)
SECRETS = {
    "psk": (NM.SETTING_WIRELESS_SECURITY_SETTING_NAME, "psk", "psk-flags"),
    "password": (NM.SETTING_802_1X_SETTING_NAME, "password", "password-flags"),
    "keypass": (NM.SETTING_802_1X_SETTING_NAME, "private-key-password", "private-key-password-flags"),
}


def out(obj):
    print(json.dumps(obj, ensure_ascii=False, separators=(",", ":")))


def fail(code, arg=""):
    out({"ok": False, "code": code, "arg": arg, "error": code + (": " + arg if arg else "")})
    sys.exit(1)


def cmd_secrets(uuid):
    if not re.fullmatch(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", uuid or ""):
        fail("invalid_uuid", uuid or "")
    try:
        req = json.loads(sys.stdin.readline(65536))
    except ValueError:
        fail("invalid_argument")
    if not isinstance(req, dict) or not req or any(k not in SECRETS for k in req):
        fail("invalid_argument")
    for k, v in req.items():
        if not isinstance(v, str) or v == "" or "\n" in v:
            fail("invalid_argument", k)
    try:
        client = NM.Client.new(None)
    except GLib.Error as e:
        fail("nmcli", e.message)
    con = client.get_connection_by_uuid(uuid)
    if con is None or con.get_connection_type() != NM.SETTING_WIRELESS_SETTING_NAME:
        fail("connection_not_found", uuid)
    # Load the secrets already saved, so they aren't lost when saving.
    for name in {s[0] for s in SECRETS.values()}:
        if con.get_setting_by_name(name) is None:
            continue
        try:
            con.update_secrets(name, con.get_secrets(name, None))
        except GLib.Error:
            pass
    for k, v in req.items():
        name, prop, flags = SECRETS[k]
        setting = con.get_setting_by_name(name)
        if setting is None:
            fail("not_editable", k)
        setting.set_property(prop, v)
        setting.set_property(flags, NM.SettingSecretFlags.NONE)
    try:
        con.commit_changes(True, None)
    except GLib.Error as e:
        fail("save_failed", e.message)
    out({"ok": True, "code": "saved", "arg": ""})


def main():
    a = sys.argv[1:]
    if len(a) == 2 and a[0] == "secrets":
        cmd_secrets(a[1])
    else:
        fail("invalid_argument")


if __name__ == "__main__":
    main()

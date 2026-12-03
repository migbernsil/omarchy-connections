#!/bin/bash
# Backend of the miguel.connections plugin: reads and changes NetworkManager
# connections (nmcli) and Bluetooth devices (bluetoothctl). All output is one-line JSON.
#
#   backend.sh state                         overall state (radios, connections, Bluetooth)
#   backend.sh conn-show <uuid>              editable fields of a connection
#   backend.sh conn-up|conn-down <uuid>      activate / deactivate
#   backend.sh conn-delete <uuid>            forget (delete) a saved connection
#   backend.sh eth-add <device> <name>       creates a new wired profile for that card (DHCP)
#   backend.sh conn-set <uuid> <k> <v>...    change fields (backs up first)
#   backend.sh conn-backups <uuid>           lists the backups of that connection
#   backend.sh conn-restore <file>           restores a backup
#   backend.sh backup-delete <file>          deletes a backup
#   backend.sh settings-get                  plugin settings (e.g. maxBackups)
#   backend.sh settings-set maxBackups <n>   how many backups to keep per connection (0 = none)
#   backend.sh hw-info <device>              details of a network card
#   backend.sh wifi on|off                   Wi-Fi radio
#   backend.sh wifi-rescan                   scans for Wi-Fi networks
#   backend.sh wifi-connect <ssid>           connects to a network (stdin: 1 JSON line, see wifi_connect)
#   backend.sh wifi-cancel <ssid>            cancels a connection in progress to a new network
#   backend.sh wifi-save <uuid> [<k> <v>...] Wi-Fi: fields + security/802.1X/secrets (stdin: 1 JSON line {set, secrets})
#   backend.sh bt-power on|off               Bluetooth adapter
#   backend.sh bt-scan <seconds>             scans for new devices
#   backend.sh bt <connect|disconnect|pair|trust|remove> <mac>
#   backend.sh vpn-types                     VPN types and whether their support is installed
#   backend.sh vpn-install <type>            opens a terminal installing the package for the type
#   backend.sh vpn-pick                      opens the file picker (any file)
#   backend.sh vpn-import <file>             imports a VPN (type detected from the content: WireGuard / OpenVPN)
#   backend.sh vpn-auth <uuid>               save credentials or always ask (stdin: 1 JSON line {save, user, password})
#   backend.sh vpn-up <uuid>                 connects with what the VPN asks for, for this connection only
#                                            (stdin: JSON {user, password, certPass, proxyPass, code}; all optional)
#   backend.sh vpn-secret <uuid> <secret>    key password (cert-pass) or proxy password (http-proxy-password):
#                                            save or always ask (stdin: {save, password})
#   backend.sh wg-save <uuid> [<k> <v>...]   WireGuard: fields + peers/port/MTU (stdin: 1 JSON line, see wgtool.py)
#   backend.sh wg-export <uuid>              WireGuard: picks a folder and writes a .conf there (never overwrites)
#   backend.sh ovpn-export <uuid>            OpenVPN: picks a folder and writes a portable .ovpn there (see ovpntool.py)
#   backend.sh ovpn-save <uuid> [<k> <v>...] OpenVPN: fields + vpn.data/secondaries (stdin: 1 JSON line {set, remove, secondaries})
#   backend.sh pick-file [title]             opens the file picker and returns the chosen path
#   backend.sh about                         plugin and tool versions, and folders used
#   backend.sh copy                          copies text (1 line of stdin, JSON string)
#   backend.sh open-url <https://...>        opens a link in the browser
#
# Arguments never go through eval: they go straight to nmcli/bluetoothctl.
set -uo pipefail

# nmcli translates states and errors into the system language, but this script
# recognises them by their English text ("need authentication", "Secrets were
# required"...). Untranslated output keeps that working on every system, and
# technical messages stay in English, like Omarchy's own diagnostics.
# C.UTF-8 keeps UTF-8 handling (SSIDs, names); LANGUAGE would override it.
# Programs shown to the user (file picker, terminal, browser) get the user's
# own locale back: run them as "${USER_ENV[@]}" <command>.
USER_ENV=(env -u LC_ALL)
[[ -n ${LC_ALL:-} ]] && USER_ENV+=("LC_ALL=$LC_ALL")
[[ -n ${LANGUAGE:-} ]] && USER_ENV+=("LANGUAGE=$LANGUAGE")
export LC_ALL=C.UTF-8
unset LANGUAGE

# Everything this script creates (backups, settings, temporary files) is private:
# backups hold addresses, endpoints and 802.1X identities.
umask 077

PLUGIN_DIR=$(dirname "$(readlink -f "$0")")
WGTOOL="$PLUGIN_DIR/wgtool.py"
OVPNTOOL="$PLUGIN_DIR/ovpntool.py"
WIFITOOL="$PLUGIN_DIR/wifitool.py"
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/miguel-connections/backups"
SETTINGS_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/miguel-connections/settings.json"
DEFAULT_MAX_BACKUPS=4

# How many backups to keep per connection (0 = no backups).
max_backups() {
  local n
  n=$(jq -r '.maxBackups // empty' "$SETTINGS_FILE" 2>/dev/null)
  [[ $n =~ ^[0-9]+$ ]] && ((n <= 100)) && echo "$n" || echo "$DEFAULT_MAX_BACKUPS"
}

# Deletes a connection's oldest backups above the limit.
prune_backups() {
  local uuid=$1 max files gone_certs
  max=$(max_backups)
  # Names end in YYYYMMDD-HHMMSS: newest first in byte order.
  mapfile -t files < <(LC_ALL=C ls -1 "$BACKUP_DIR/$uuid"-*.json 2>/dev/null | LC_ALL=C sort -r)
  ((${#files[@]} > max)) || return 0
  # Certificates only the dropped backups still pointed to go with them.
  mapfile -t gone_certs < <(backup_cert_files "${files[@]:max}")
  rm -f -- "${files[@]:max}"
  ((${#gone_certs[@]})) && delete_unused_certs "${gone_certs[@]}"
  return 0
}

# Certificate copies (under $CERT_DIR) that the given backup files point to.
backup_cert_files() {
  local b
  for b in "$@"; do
    [[ -f $b ]] && jq -r --arg d "$CERT_DIR/" '(.vpnData // {}), (.wifiSec // {}) | .[] | strings | select(startswith($d))' "$b" 2>/dev/null
  done | sort -u
}

# Fields the panel can read and change.
EDITABLE_KEYS=(
  connection.id connection.autoconnect connection.autoconnect-priority connection.interface-name
  ipv4.method ipv4.addresses ipv4.gateway ipv4.dns ipv4.dns-search ipv4.ignore-auto-dns ipv4.routes ipv4.never-default ipv4.dns-priority
  vpn.persistent
  ipv6.method ipv6.addresses ipv6.gateway ipv6.dns ipv6.dns-search ipv6.ignore-auto-dns ipv6.routes ipv6.never-default ipv6.addr-gen-mode ipv6.dns-priority
  802-3-ethernet.mtu 802-3-ethernet.cloned-mac-address
  802-3-ethernet.auto-negotiate 802-3-ethernet.speed 802-3-ethernet.duplex 802-3-ethernet.wake-on-lan
  802-11-wireless.mtu 802-11-wireless.cloned-mac-address 802-11-wireless.hidden
  802-11-wireless.band 802-11-wireless.powersave 802-11-wireless.mac-address-randomization
  ethtool.feature-tso ethtool.feature-gso ethtool.feature-gro ethtool.feature-rx ethtool.feature-tx
)
# ethtool.* settings only show up in "nmcli -t -f" when they are set;
# they are read one by one with "-g" (empty = NetworkManager leaves it alone).
ETHTOOL_KEYS=(ethtool.feature-tso ethtool.feature-gso ethtool.feature-gro ethtool.feature-rx ethtool.feature-tx)

# Replies carry a code the panel translates (i18n/*.json, keys "msg.<code>").
# "arg" carries a value to put in the sentence (network name, field, ...). Errors coming
# straight from nmcli use the code "nmcli" and are shown as nmcli writes them.
fail() { local c=$1; shift; jq -cn --arg c "$c" --arg a "$*" '{ok:false, code:$c, arg:$a, error:(if $a != "" then $c + ": " + $a else $c end)}'; exit 1; }
ok() { jq -cn --arg c "$1" --arg a "${2:-}" '{ok:true, code:$c, arg:$a}'; }

# One property of a profile, as stored. "nmcli -g" escapes ':' and '\' with a
# '\' (SSID "a:b" comes out as "a\:b"); this undoes it.
nm_get() { nmcli -g "$1" connection show "$2" 2>/dev/null | sed 's/\\\(.\)/\1/g'; }

valid_uuid() { [[ $1 =~ ^[0-9a-fA-F-]{36}$ ]] || fail invalid_uuid; }
valid_mac() { [[ $1 =~ ^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$ ]] || fail invalid_mac; }
editable() { local k; for k in "${EDITABLE_KEYS[@]}"; do [[ $k == "$1" ]] && return 0; done; return 1; }

# nmcli -t escapes ':' and '\' with '\'. Splits a line into fields.
split_terse() {
  local line=$1 field="" i c out=()
  for ((i = 0; i < ${#line}; i++)); do
    c=${line:i:1}
    if [[ $c == '\' && $((i + 1)) -lt ${#line} ]]; then field+=${line:i+1:1}; ((i++)); continue; fi
    if [[ $c == ':' ]]; then out+=("$field"); field=""; continue; fi
    field+=$c
  done
  out+=("$field")
  printf '%s\0' "${out[@]}"
}

kind_of() {
  case $1 in
  802-3-ethernet) echo ethernet ;;
  802-11-wireless) echo wifi ;;
  vpn | wireguard) echo vpn ;;
  bluetooth) echo bluetooth ;;
  loopback | bridge | tun | dummy) echo skip ;;
  *) echo other ;;
  esac
}

# IPs, gateway, DNS and domains in use on a device (for active connections).
ip_json() {
  nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP4.DOMAIN,IP6.ADDRESS,IP6.GATEWAY,IP6.DNS,GENERAL.HWADDR device show "$1" 2>/dev/null |
    jq -Rn '[inputs | capture("^(?<k>[A-Z0-9]+\\.[A-Z-]+)(\\[[0-9]+\\])?:(?<v>.*)$")] |
      def all($k): map(select(.k == $k) | .v | select(. != "" and . != "--"));
      def one($k): (all($k) | first // "");
      {ip4:all("IP4.ADDRESS"), gw4:one("IP4.GATEWAY"), dns4:all("IP4.DNS"), domains:all("IP4.DOMAIN"),
       ip6:all("IP6.ADDRESS"), gw6:one("IP6.GATEWAY"), dns6:all("IP6.DNS"), mac:one("GENERAL.HWADDR")}'
}

# IPs of an active connection by profile (not by device). Needed for "vpn"-type
# VPNs (OpenVPN...): NetworkManager says they are "on" the physical device (the
# wired/Wi-Fi link the tunnel goes through); the tunnel IPs only show up by profile.
ip_json_conn() {
  nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP4.DOMAIN,IP6.ADDRESS,IP6.GATEWAY,IP6.DNS connection show "$1" 2>/dev/null |
    jq -Rn '[inputs | capture("^(?<k>[A-Z0-9]+\\.[A-Z-]+)(\\[[0-9]+\\])?:(?<v>.*)$")] |
      def all($k): map(select(.k == $k) | .v | select(. != "" and . != "--"));
      def one($k): (all($k) | first // "");
      {ip4:all("IP4.ADDRESS"), gw4:one("IP4.GATEWAY"), dns4:all("IP4.DNS"), domains:all("IP4.DOMAIN"),
       ip6:all("IP6.ADDRESS"), gw6:one("IP6.GATEWAY"), dns6:all("IP6.DNS"), mac:""}'
}

# IPs of a connected "vpn"-type VPN. NetworkManager ties it to the physical device
# (GENERAL.DEVICES and IP-IFACE give the wired/Wi-Fi one) and even reports that
# device's link-local IPv6. So: IPv4/DNS by profile, the tunnel device found from the
# VPN's IPv4 (e.g. tun0), and the IPv6 read from the kernel on that device.
vpn_ip_json() {
  local uuid=$1 info addr dev ip6 server
  info=$(ip_json_conn "$uuid")
  addr=$(jq -r '.ip4[0] // "" | sub("/.*"; "")' <<<"$info")
  [[ -n $addr ]] && dev=$(ip -j -4 addr show 2>/dev/null | jq -r --arg a "$addr" 'first(.[] | select(any(.addr_info[]?; .local == $a)) | .ifname) // empty')
  ip6='[]'
  [[ -n $dev ]] && ip6=$(ip -j -6 addr show dev "$dev" 2>/dev/null | jq -c '[.[]?.addr_info[]? | "\(.local)/\(.prefixlen)"]')
  # Server the tunnel is connected to (only in the full listing of the active profile).
  server=$(nmcli -t connection show "$uuid" 2>/dev/null | sed -n 's/^VPN\.GATEWAY://p' | head -1 | sed 's/\\:/:/g')
  jq -c --arg dev "${dev:-}" --argjson ip6 "${ip6:-[]}" --arg server "$server" '. + {dev:$dev, ip6:$ip6, server:$server}' <<<"$info"
}

# Date (epoch) when the first of an OpenVPN VPN's certificates expires (CA or
# client), or empty. For the warning in the list, without opening the editor.
vpn_cert_end() {
  local f e min=""
  while IFS= read -r f; do
    [[ -r $f ]] && grep -q 'BEGIN CERTIFICATE' -- "$f" 2>/dev/null || continue
    e=$(openssl x509 -noout -enddate -in "$f" 2>/dev/null | sed 's/^notAfter=//')
    e=$(date -u -d "$e" +%s 2>/dev/null) || continue
    [[ -z $min || $e -lt $min ]] && min=$e
  done < <(vpn_data_json "$1" | jq -r '.ca // empty, .cert // empty')
  echo "$min"
}

connections_json() {
  local line f iface present devices
  # Devices present right now (plugged into the computer).
  devices=" $(nmcli -t -f DEVICE device 2>/dev/null | tr '\n' ' ') "
  while IFS= read -r line; do
    mapfile -d '' -t f < <(split_terse "$line")
    [[ $(kind_of "${f[2]}") == skip ]] && continue
    # Device the profile is bound to (NetworkManager wired profiles are bound to
    # a device). Without a device set, it counts as present.
    iface=$(nm_get connection.interface-name "${f[1]}")
    local ssid=""
    [[ ${f[2]} == 802-11-wireless ]] && ssid=$(nm_get 802-11-wireless.ssid "${f[1]}")
    present=true
    [[ -n $iface && $devices != *" $iface "* ]] && present=false
    local vpntype="" askpw=false askkey=false askproxy=false certend=""
    case ${f[2]} in
    wireguard) vpntype=wireguard; present=true ;;
    vpn)
      vpntype=$(nmcli -g vpn.service-type connection show "${f[1]}" 2>/dev/null)
      vpntype=${vpntype##*.}; present=true
      # Asks for the password when connecting? (type with a password and password-flags=2 "always ask")
      local vdata; vdata=$(nmcli -g vpn.data connection show "${f[1]}" 2>/dev/null)
      local asks; asks=$(vpn_asks "$vdata")
      [[ $asks == *password* ]] && askpw=true
      [[ $asks == *keypass* ]] && askkey=true
      [[ $asks == *proxypass* ]] && askproxy=true
      [[ $vpntype == openvpn ]] && certend=$(vpn_cert_end "${f[1]}") ;;
    esac
    local ipinfo=null
    if [[ ${f[6]:-} == activated && ${f[2]} == vpn ]]; then
      ipinfo=$(vpn_ip_json "${f[1]}")
      # Tunnel device (e.g. tun0) instead of the physical device it goes through: the routes
      # and the "Interface" section of the details come from it.
      local tdev; tdev=$(jq -r '.dev // empty' <<<"$ipinfo")
      [[ -n $tdev ]] && f[3]=$tdev
    elif [[ ${f[6]:-} == activated && -n ${f[3]} ]]; then
      ipinfo=$(ip_json "${f[3]}")
    fi
    jq -cn --arg name "${f[0]}" --arg uuid "${f[1]}" --arg type "${f[2]}" --arg kind "$(kind_of "${f[2]}")" \
      --arg device "${f[3]}" --arg active "${f[4]}" --arg auto "${f[5]}" --arg state "${f[6]:-}" \
      --arg iface "$iface" --argjson present "$present" --argjson ip "${ipinfo:-null}" --arg ssid "$ssid" --arg vpnType "$vpntype" --argjson askPassword "$askpw" --argjson askKeyPass "$askkey" --argjson askProxyPass "$askproxy" \
      --arg certEnd "$certend" --argjson now "$(date +%s)" \
      '{name:$name, uuid:$uuid, type:$type, kind:$kind, device:$device,
        active:($state=="activated"), activating:($state=="activating"), autoconnect:($auto=="yes"), state:$state,
        iface:$iface, present:$present, ip:$ip, ssid:$ssid, vpnType:$vpnType, askPassword:$askPassword, askKeyPass:$askKeyPass, askProxyPass:$askProxyPass,
        certExpires:(if $certEnd == "" then "" else ($certEnd | tonumber | strftime("%Y-%m-%d")) end),
        certDays:(if $certEnd == "" then null else ((($certEnd | tonumber) - $now) / 86400 | floor) end)}'
  done < <(nmcli -t -f NAME,UUID,TYPE,DEVICE,ACTIVE,AUTOCONNECT,STATE connection show 2>/dev/null) | jq -cs .
}

devices_json() {
  local line f
  while IFS= read -r line; do
    mapfile -d '' -t f < <(split_terse "$line")
    [[ ${f[1]} == loopback ]] && continue
    jq -cn --arg device "${f[0]}" --arg type "${f[1]}" --arg state "${f[2]}" --arg connection "${f[3]:-}" \
      '{device:$device, type:$type, state:$state, connection:$connection}'
  done < <(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null) | jq -cs .
}

# Is BlueZ (bluetoothd) running? Asked on the system bus: without it,
# bluetoothctl would sit waiting for it until its timeout.
bluez_running() { busctl --system status org.bluez >/dev/null 2>&1; }

bt_json() {
  local mac name info
  bluez_running || { echo '[]'; return; }
  while read -r _ mac name; do
    [[ $mac =~ ^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$ ]] || continue
    info=$(timeout 3 bluetoothctl info "$mac" 2>/dev/null)
    jq -cn --arg mac "$mac" --arg fallback "$name" --arg info "$info" '
      def field($k): ($info | split("\n") | map(select(test("^\\s*" + $k + ": "))) | first // "" | sub("^\\s*" + $k + ": "; ""));
      def yes($k): field($k) == "yes";
      (field("Battery Percentage") | capture("\\((?<p>[0-9]+)\\)").p // null) as $bat |
      {mac:$mac, name:(field("Alias") | if . == "" then $fallback else . end), icon:field("Icon"),
       paired:yes("Paired"), trusted:yes("Trusted"), connected:yes("Connected"), blocked:yes("Blocked"),
       battery:(if $bat then ($bat|tonumber) else null end)}'
  done < <(timeout 3 bluetoothctl devices 2>/dev/null) | jq -cs 'sort_by((.connected|not), (.paired|not), .name)'
}

# Visible Wi-Fi networks, one per SSID (the strongest signal), marking the saved ones.
wifi_json() {
  local saved line f uuid
  saved=$(for uuid in $(nmcli -t -f UUID,TYPE connection show | awk -F: '$2=="802-11-wireless"{print $1}'); do
    nm_get 802-11-wireless.ssid "$uuid"
  done | jq -Rcs 'split("\n") | map(select(. != ""))')
  while IFS= read -r line; do
    mapfile -d '' -t f < <(split_terse "$line")
    [[ -n ${f[1]:-} ]] || continue   # hidden networks (no name) are left out
    jq -cn --arg inuse "${f[0]}" --arg ssid "${f[1]}" --arg signal "${f[2]:-0}" --arg sec "${f[3]:-}" --arg freq "${f[4]:-}" \
      '{ssid:$ssid, inUse:($inuse=="*"), signal:($signal|tonumber? // 0),
        band:(($freq | capture("(?<m>[0-9]+)").m | tonumber? // 0) as $m
              | if $m >= 5925 then "6 GHz" elif $m >= 4900 then "5 GHz" elif $m >= 2400 then "2.4 GHz" else "" end),
        security:$sec, secured:($sec != "" and $sec != "--"),
        enterprise:($sec|test("802\\.1X")), wep:($sec|test("WEP"))}'
  done < <(nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY,FREQ device wifi list --rescan no 2>/dev/null) |
    jq -cs --argjson saved "${saved:-[]}" '
      group_by(.ssid) | map(sort_by(-.signal) | .[0] + {inUse: (map(.inUse) | any),
        bands: (map(.band) | map(select(. != "")) | unique)})
      | map(. + {saved: (.ssid as $s | $saved | index($s) != null)})
      | sort_by((.inUse|not), -.signal)'
}

# Real hardware block, according to NetworkManager. (Don't use rfkill directly:
# on Dell laptops the dell-wifi software block shows on phy0 as
# "hard blocked" without being one, and NetworkManager unblocks it by itself.)
wifi_hw_blocked() {
  [[ $(nmcli -t -f WIFI-HW radio 2>/dev/null) == disabled ]]
}

# IPv4 and IPv6 routes of the main table (no multicast, IPv6 link-local or local
# routes), with family, destination, gateway, device and metric.
routes_json() {
  {
    ip -j -4 route show 2>/dev/null | jq -c '.[] | . + {family:4}'
    ip -j -6 route show 2>/dev/null | jq -c '.[] | select(.dst != "multicast" and (.dst | startswith("fe80:") | not)) | . + {family:6}'
  } | jq -cs 'map({family, dst, gateway:(.gateway // ""), dev:(.dev // ""), metric:(.metric // 0),
                   protocol:(.protocol // ""), scope:(.scope // ""), src:(.prefsrc // "")})'
}

# ---------- hardware ----------
# MAC in use and permanent MAC (the one burned into the card). "ip" only shows "permaddr"
# when they differ (cloned or random MAC); otherwise the permanent one is the current one.
mac_json() {
  local dev=$1 cur perm
  [[ -n $dev && -e /sys/class/net/$dev ]] || { echo null; return; }
  cur=$(cat "/sys/class/net/$dev/address" 2>/dev/null)
  perm=$(ip link show dev "$dev" 2>/dev/null | grep -o 'permaddr [0-9a-fA-F:]*' | awk '{print $2}')
  [[ -z $perm ]] && command -v ethtool >/dev/null && perm=$(ethtool -P "$dev" 2>/dev/null | awk '{print $NF}')
  [[ $perm =~ ^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$ && $perm != 00:00:00:00:00:00 ]] || perm=$cur
  jq -cn --arg c "${cur^^}" --arg p "${perm^^}" '{current:$c, permanent:$p, changed:($c != $p)}'
}

have_ethtool() { command -v ethtool >/dev/null 2>&1; }
valid_dev() { [[ $1 =~ ^[A-Za-z0-9._-]{1,15}$ && -e /sys/class/net/$1 ]] || fail invalid_device "$1"; }

# Physical medium: copper, fiber, air (wireless), virtual (tunnel), cable
# (wired, no ethtool to tell the kind) or "" if unknown.
medium_of() {
  local dev=$1 type=$2 info port ports
  case $type in
  wifi | bt) echo air; return ;;
  wireguard | tun | vpn) echo virtual; return ;;
  ethernet) ;;
  *) echo ""; return ;;
  esac
  if ! command -v ethtool >/dev/null; then echo cable; return; fi
  info=$(ethtool "$dev" 2>/dev/null)
  port=$(sed -n 's/^\s*Port: //p' <<<"$info" | head -1)
  ports=$(sed -n 's/^\s*Supported ports: //p' <<<"$info" | head -1)
  case $port in
  *FIBRE* | *Fibre* | *fibre*) echo fiber; return ;;
  "Twisted Pair" | *"Direct Attach Copper"*) echo copper; return ;;
  esac
  # With no cable plugged in the port may show as "MII": use the supported ports.
  case $ports in
  *FIBRE*) echo fiber ;;
  *TP* | *"Direct Attach"*) echo copper ;;
  *) echo cable ;;
  esac
}

# Speed negotiated now: wired from sysfs (no ethtool needed), Wi-Fi from iw.
link_speed() {
  local dev=$1 type=$2 sp dp rate
  if [[ $type == ethernet ]]; then
    [[ $(cat "/sys/class/net/$dev/carrier" 2>/dev/null) == 1 ]] || return 0
    sp=$(cat "/sys/class/net/$dev/speed" 2>/dev/null); dp=$(cat "/sys/class/net/$dev/duplex" 2>/dev/null)
    [[ $sp =~ ^[0-9]+$ && $sp -gt 0 ]] && echo "${sp}|${dp}"
  elif [[ $type == wifi ]] && command -v iw >/dev/null; then
    rate=$(iw dev "$dev" link 2>/dev/null | sed -n 's/^\s*tx bitrate: \([0-9.]*\) MBit\/s.*/\1/p' | head -1)
    [[ -n $rate ]] && echo "${rate%.*}|"
  fi
}

# Network cards (wired and Wi-Fi) with vendor, model and current speed.
hardware_json() {
  local line f dev type st conn info sp
  while IFS= read -r line; do
    mapfile -d '' -t f < <(split_terse "$line")
    dev=${f[0]}; type=${f[1]}; st=${f[2]}; conn=${f[3]:-}
    [[ $type == ethernet || $type == wifi ]] || continue
    [[ $dev == veth* || $dev == docker* || $dev == br-* ]] && continue
    info=$(nmcli -t -f GENERAL.VENDOR,GENERAL.PRODUCT,GENERAL.DRIVER device show "$dev" 2>/dev/null)
    sp=$(link_speed "$dev" "$type")
    jq -cn --arg dev "$dev" --arg type "$type" --arg st "$st" --arg conn "$conn" --arg info "$info" --arg sp "$sp" \
      --arg mac "$(mac_json "$dev" | jq -r '.permanent // empty')" \
      --arg medium "$(medium_of "$dev" "$type")" '
      def field($k): ($info | split("\n") | map(select(startswith($k + ":"))) | first // "" | sub("^[^:]*:"; ""));
      {device:$dev, type:$type, state:$st, connection:$conn, medium:$medium, mac:$mac,
       vendor:field("GENERAL.VENDOR"), product:field("GENERAL.PRODUCT"), driver:field("GENERAL.DRIVER"),
       speed:(if $sp == "" then null else ($sp | split("|")[0] | tonumber) end),
       duplex:(if $sp == "" then "" else ($sp | split("|")[1]) end)}'
  done < <(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null) | jq -cs .
}

# List of ethtool link modes ("10baseT/Half 100baseT/Full ..."), which
# continues on the next lines until another "field:" shows up. Returns a JSON array.
eth_modes() {
  awk -v k="$2" '
    f { if ($0 ~ /:/) exit; print; next }
    $0 ~ "^[ \t]*" k ":" { f = 1; sub(/^[^:]*:[ \t]*/, ""); print }' <<<"$1" |
    tr -s ' \t' '\n' | grep -v -E '^(Not|reported)?$' | jq -Rcs 'split("\n") | map(select(. != ""))'
}

# Details of a card. Parts that need ethtool are empty without it.
hw_info() {
  local dev=$1 type gen eth="" drv="" feats="" link="" bands=""
  valid_dev "$dev"
  type=$(nmcli -g GENERAL.TYPE device show "$dev" 2>/dev/null)
  gen=$(nmcli -t -f GENERAL,CAPABILITIES device show "$dev" 2>/dev/null)
  if have_ethtool; then
    [[ $type == ethernet ]] && eth=$(ethtool "$dev" 2>/dev/null)
    drv=$(ethtool -i "$dev" 2>/dev/null)
    feats=$(ethtool -k "$dev" 2>/dev/null)
  fi
  if [[ $type == wifi ]] && command -v iw >/dev/null; then
    link=$(iw dev "$dev" link 2>/dev/null)
    bands=$(nmcli -t -f WIFI-PROPERTIES device show "$dev" 2>/dev/null)
  fi
  jq -cn --arg dev "$dev" --arg type "$type" --arg gen "$gen" --arg eth "$eth" --arg drv "$drv" --argjson macinfo "$(mac_json "$dev")" \
    --arg feats "$feats" --arg link "$link" --arg bands "$bands" --argjson ethtool "$(have_ethtool && echo true || echo false)" \
    --argjson sup "$(eth_modes "$eth" "Supported link modes")" --argjson adv "$(eth_modes "$eth" "Advertised link modes")" \
    --argjson partner "$(eth_modes "$eth" "Link partner advertised link modes")" \
    --arg medium "$(medium_of "$dev" "$type")" '
    def kv($txt; $k): ($txt | split("\n") | map(select(startswith($k + ":"))) | first // "" | sub("^[^:]*:\\s*"; ""));
    def ekv($k): ($eth | split("\n") | map(select(test("^\\s*" + $k + ":"))) | first // "" | sub("^[^:]*:\\s*"; ""));
    def feat($k): ($feats | split("\n") | map(select(startswith($k + ":"))) | first // "" | sub("^[^:]*:\\s*"; ""));
    {ok:true, device:$dev, type:$type, ethtool:$ethtool, mac:$macinfo, medium:$medium,
     general:{vendor:kv($gen; "GENERAL.VENDOR"), product:kv($gen; "GENERAL.PRODUCT"),
              driver:kv($gen; "GENERAL.DRIVER"), driverVersion:kv($gen; "GENERAL.DRIVER-VERSION"),
              firmware:kv($gen; "GENERAL.FIRMWARE-VERSION"), mac:kv($gen; "GENERAL.HWADDR"),
              mtu:kv($gen; "GENERAL.MTU"), state:kv($gen; "GENERAL.STATE"), connection:kv($gen; "GENERAL.CONNECTION"),
              maxSpeed:kv($gen; "CAPABILITIES.SPEED"), bus:kv($drv; "bus-info")},
     ethernet:(if $eth == "" then null else
       {supported:$sup, advertised:$adv, partner:$partner,
        autonegSupported:(ekv("Supports auto-negotiation") == "Yes"), autoneg:ekv("Auto-negotiation"),
        speed:ekv("Speed"), duplex:ekv("Duplex"), port:ekv("Port"), link:(ekv("Link detected") == "yes")} end),
     offloads:(if $feats == "" then null else
       {tso:feat("tcp-segmentation-offload"), gso:feat("generic-segmentation-offload"),
        gro:feat("generic-receive-offload"), rx:feat("rx-checksumming"), tx:feat("tx-checksumming")} end),
     wifi:(if $type != "wifi" then null else
       {bands:[("2GHZ","5GHZ","6GHZ") as $b | select(kv($bands; "WIFI-PROPERTIES." + $b) == "yes") | ($b | sub("GHZ"; " GHz") | sub("^2 "; "2.4 "))],
        wpa2:(kv($bands; "WIFI-PROPERTIES.WPA2") == "yes"),
        connected:($link | test("^Connected")),
        ssid:kv($link | gsub("\t"; ""); "SSID"), freq:kv($link | gsub("\t"; ""); "freq"),
        signal:kv($link | gsub("\t"; ""); "signal"), txRate:kv($link | gsub("\t"; ""); "tx bitrate"),
        rxRate:kv($link | gsub("\t"; ""); "rx bitrate")} end)}'
}

state() {
  local wifi bt_power="no" bt_discovering="no" bt_present=false show hw=false wifilist='[]' wifi_present=false
  wifi=$(nmcli -t -f WIFI radio 2>/dev/null)
  # The Wi-Fi radio switch says "enabled" even on a machine without a Wi-Fi card.
  nmcli -t -f TYPE device 2>/dev/null | grep -qx wifi && wifi_present=true
  $wifi_present || wifi=disabled
  wifi_hw_blocked && hw=true
  # Secondary background colour of the theme (for the section boxes), if any.
  local theme_colors="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/theme/colors.toml" section_bg=""
  [[ -r $theme_colors ]] && section_bg=$(sed -n 's/^lighter_background *= *"\(#[0-9A-Fa-f]\{6\}\)".*/\1/p' "$theme_colors" | head -1)
  [[ $wifi == enabled ]] && wifilist=$(wifi_json)
  if bluez_running && show=$(timeout 3 bluetoothctl show 2>/dev/null) && [[ -n $show ]]; then
    bt_present=true
    bt_power=$(sed -n 's/^\s*Powered: //p' <<<"$show" | head -1)
    bt_discovering=$(sed -n 's/^\s*Discovering: //p' <<<"$show" | head -1)
  fi
  jq -cn --arg wifi "$wifi" --argjson btPresent "$bt_present" --arg btPower "$bt_power" --arg btDisc "$bt_discovering" \
    --argjson connections "$(connections_json)" --argjson devices "$(devices_json)" --argjson bluetooth "$(bt_json)" \
    --argjson hardware "$(hardware_json)" --argjson ethtool "$(have_ethtool && echo true || echo false)" \
    --argjson routes "$(routes_json)" \
    --argjson wifiHwBlocked "$hw" --argjson wifiPresent "$wifi_present" --argjson wifiNetworks "${wifilist:-[]}" --arg sectionBg "$section_bg" \
    '{ok:true, sectionBg:$sectionBg, hardware:$hardware, ethtool:$ethtool, routes:$routes, wifiEnabled:($wifi=="enabled"), wifiPresent:$wifiPresent, wifiHwBlocked:$wifiHwBlocked, wifiNetworks:$wifiNetworks, btPresent:$btPresent, btPowered:($btPower=="yes"),
      btDiscovering:($btDisc=="yes"), connections:$connections, devices:$devices, bluetooth:$bluetooth}'
}

# Editable fields of a profile, as JSON {key: value}. Fields that don't exist
# for the type (e.g. wireless on a wired connection) are left out.
read_fields() {
  local uuid=$1 fields out line k type
  # 802-11-wireless.ssid: display only (not in EDITABLE_KEYS, never changed).
  fields=$(IFS=,; echo "connection.type,connection.uuid,802-11-wireless.ssid,vpn.service-type,${EDITABLE_KEYS[*]}")
  out=$(nmcli -t -f "$fields" connection show "$uuid" 2>&1) || { echo "$out" >&2; return 1; }
  type=$(sed -n 's/^connection\.type://p' <<<"$out")
  {
    while IFS= read -r line; do
      jq -cn --arg k "${line%%:*}" --arg v "${line#*:}" '{($k):$v}'
    done <<<"$out"
    if [[ $type == 802-3-ethernet ]]; then
      for k in "${ETHTOOL_KEYS[@]}"; do
        jq -cn --arg k "$k" --arg v "$(nmcli -g "$k" connection show "$uuid" 2>/dev/null)" '{($k):$v}'
      done
    fi
  } | jq -cs 'add // {}'
}

conn_show() {
  valid_uuid "$1"
  local fields
  # Private temporary files (mktemp), not predictable names in a shared /tmp.
  local errf tmpf
  errf=$(mktemp) && tmpf=$(mktemp) || fail save_failed tmp
  fields=$(read_fields "$1" 2>"$errf") || { local e; e=$(cat "$errf"); rm -f "$errf" "$tmpf"; fail nmcli "$e"; }
  rm -f "$errf"
  local dev
  dev=$(jq -r '."connection.interface-name" // ""' <<<"$fields")
  [[ -z $dev ]] && dev=$(nmcli -g GENERAL.DEVICES connection show "$1" 2>/dev/null)
  jq -cn --argjson f "$fields" --argjson mac "$(mac_json "$dev")" '{ok:true, fields:$f, mac:$mac}' >"$tmpf"
  # Values actually in use (only exist while the connection is active).
  local live
  live=$(nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS,IP6.GATEWAY,IP6.DNS connection show "$1" 2>/dev/null |
    jq -Rn '[inputs | capture("^(?<k>IP[46])\\.(?<f>[A-Z]+)(\\[[0-9]+\\])?:(?<v>.*)$")] |
      group_by(.k + .f) | map({key: ((.[0].k | ascii_downcase | sub("ip"; "ipv")) + "." + (.[0].f | ascii_downcase)),
                               value: (map(.v) | map(select(. != "")) | join(", "))}) | from_entries')
  # WireGuard: peers, port, MTU and our public key (via libnm; the private and
  # preshared keys never leave wgtool.py).
  local wg='null'
  if [[ $(jq -r '."connection.type"' <<<"$fields") == wireguard ]]; then
    wg=$("$WGTOOL" read "$1" 2>/dev/null) || wg='null'
  fi
  local ovpn='null'
  [[ $(jq -r '."vpn.service-type" // ""' <<<"$fields") == *openvpn ]] && ovpn=$(ovpn_json "$1")
  local wifi='null'
  [[ $(jq -r '."connection.type"' <<<"$fields") == 802-11-wireless ]] && wifi=$(wifi_sec_json "$1")
  jq -c --argjson live "${live:-{\}}" --argjson wg "${wg:-null}" --argjson ovpn "${ovpn:-null}" --argjson wifi "${wifi:-null}" \
    '. + {live:$live, wg:$wg, ovpn:$ovpn, wifi:$wifi}' "$tmpf"
  rm -f "$tmpf"
}

backup() {
  local uuid=$1; shift
  local ts file fields out
  # Backups turned off: creates nothing (returns an empty path).
  (( $(max_backups) > 0 )) || return 0
  mkdir -p "$BACKUP_DIR"
  # Folders and backups made by earlier versions were readable by others.
  chmod 700 "$BACKUP_DIR" "${BACKUP_DIR%/*}" 2>/dev/null
  chmod 600 "$BACKUP_DIR"/*.json 2>/dev/null
  # Nanoseconds in the name: two saves in the same second each keep their backup.
  local now
  now=$(date +%Y%m%d-%H%M%S-%N)
  ts=${now%-*}
  file="$BACKUP_DIR/$uuid-$now.json"
  fields=$(read_fields "$uuid" 2>/dev/null) || return 1
  # WireGuard: also peers, port and MTU (no secrets; on restore, the profile keeps
  # the PresharedKeys it has for the same peers).
  local wg='null'
  if [[ $(jq -r '."connection.type"' <<<"$fields") == wireguard ]]; then
    wg=$("$WGTOOL" read "$uuid" 2>/dev/null | jq -c '{listenPort, mtu, peers: [.peers[] | del(.hasPsk)]}') || return 1
  fi
  # OpenVPN: the whole vpn.data (no secrets; username and password stay as they are).
  local vdata='null'
  [[ $(jq -r '."vpn.service-type" // ""' <<<"$fields") == *openvpn ]] && vdata=$(vpn_data_json "$uuid")
  # Wi-Fi: security type and 802.1X (no secrets).
  local wsec='null'
  [[ $(jq -r '."connection.type"' <<<"$fields") == 802-11-wireless ]] && wsec=$(wifi_sec_json "$uuid" | jq -c .data)
  jq -n --arg uuid "$uuid" --arg ts "$ts" --argjson f "$fields" --argjson wg "${wg:-null}" --argjson vdata "${vdata:-null}" --argjson wsec "${wsec:-null}" \
    '{uuid:$uuid, time:$ts, fields:($f | del(."connection.type", ."connection.uuid", ."802-11-wireless.ssid", ."vpn.service-type"))}
     + (if $wg == null then {} else {wg:$wg} end)
     + (if $vdata == null then {} else {vpnData:($vdata | del(.username, ."password-flags"))} end)
     + (if $wsec == null then {} else {wifiSec:$wsec} end)' >"$file.tmp" &&
    mv -f -- "$file.tmp" "$file" || { rm -f -- "$file.tmp"; return 1; }
  # Restoring prunes only afterwards: the backup being restored (and the
  # certificates it points to) must still be there while it is applied.
  [[ -n ${BACKUP_NO_PRUNE:-} ]] || prune_backups "$uuid"
  echo "$file"
}

# Applies the changes to an active connection. First tries "device reapply", which
# applies them on the spot without disconnecting (addresses, routes, DNS, WireGuard peers...);
# only if NetworkManager refuses it for what changed (e.g. MAC) does it reconnect.
# With "reconnect" it always reconnects: NetworkManager 1.58 aborts (assertion in
# nm-linux-platform.c) when reapplying a WireGuard that starts or stops sending
# all traffic through the tunnel (its own routing rules). Seen here.
reapply_if_active() {
  nmcli -t -f UUID connection show --active | grep -qx "$1" || return 0
  # Enterprise Wi-Fi that doesn't check the server: never re-authenticated from here.
  wifi_activation_ok "$1" || return 3
  # "vpn"-type VPNs (OpenVPN...) have no reapply of their own: "device reapply"
  # would go to the physical device the tunnel goes through. Reconnect.
  [[ $(nmcli -g connection.type connection show "$1" 2>/dev/null) == vpn ]] && { vpn_reconnect "$1"; return; }
  local dev
  dev=$(nmcli -g GENERAL.DEVICES connection show "$1" 2>/dev/null | head -1)
  [[ ${2:-} != reconnect && -n $dev ]] && nmcli device reapply "$dev" >/dev/null 2>&1 && return 0
  nmcli connection up "$1" >/dev/null 2>&1 || return 1
}

conn_set() {
  local uuid=$1; shift
  valid_uuid "$uuid"
  (($# % 2 == 0)) && { (($# > 0)) || [[ -n ${WG_JSON:-} || -n ${OVPN_JSON:-} || -n ${WIFI_JSON:-} ]]; } || fail missing_pairs
  local args=() k file out
  while (($#)); do
    k=$1
    editable "$k" || fail not_editable "$k"
    args+=("$k" "$2")
    shift 2
  done
  # When leaving manual mode, fixed addresses and gateway must go: NetworkManager
  # keeps them as extra addresses even with DHCP.
  local fam i has_addr has_gw
  for fam in ipv4 ipv6; do
    for ((i = 0; i < ${#args[@]}; i += 2)); do
      [[ ${args[i]} == "$fam.method" && ${args[i + 1]} != manual ]] || continue
      has_addr=0; has_gw=0
      for ((j = 0; j < ${#args[@]}; j += 2)); do
        [[ ${args[j]} == "$fam.addresses" ]] && has_addr=1
        [[ ${args[j]} == "$fam.gateway" ]] && has_gw=1
      done
      ((has_addr)) || args+=("$fam.addresses" "")
      ((has_gw)) || args+=("$fam.gateway" "")
      # With the protocol disabled NetworkManager doesn't accept DNS either.
      if [[ ${args[i + 1]} == disabled ]]; then
        local has_dns=0 has_search=0
        for ((j = 0; j < ${#args[@]}; j += 2)); do
          [[ ${args[j]} == "$fam.dns" ]] && args[j + 1]="" && has_dns=1
          [[ ${args[j]} == "$fam.dns-search" ]] && args[j + 1]="" && has_search=1
        done
        ((has_dns)) || args+=("$fam.dns" "")
        ((has_search)) || args+=("$fam.dns-search" "")
      fi
    done
  done
  # WireGuard: changing "all traffic through the tunnel" or the endpoint requires reconnecting (wg_reconnect_key).
  local is_wg=false full_before="" full_after="" mode=""
  [[ $(nmcli -g connection.type connection show "$uuid" 2>/dev/null) == wireguard ]] && is_wg=true
  $is_wg && full_before=$(wg_reconnect_key "$uuid")
  [[ -n ${OVPN_JSON:-} ]] && ovpn_check "$OVPN_JSON"
  [[ -n ${WIFI_JSON:-} ]] && wifi_check "$uuid" "$WIFI_JSON"
  # Pruned only once the change went through: a failed save removes its own
  # backup and must not have cost an older one.
  file=$(BACKUP_NO_PRUNE=1 backup "$uuid") || fail backup_failed
  if ((${#args[@]})); then
    out=$(nmcli connection modify "$uuid" "${args[@]}" 2>&1) || { [[ -n $file ]] && rm -f "$file"; fail nmcli "$out"; }
  fi
  # WireGuard: peers, port and MTU go through wgtool.py (keeps the secrets).
  if [[ -n ${WG_JSON:-} ]]; then
    out=$("$WGTOOL" write "$uuid" <<<"$WG_JSON" 2>/dev/null) || { ((${#args[@]})) || { [[ -n $file ]] && rm -f "$file"; }; printf '%s\n' "$out"; exit 1; }
  fi
  # Certificates the profile used before: a replaced one is deleted below if
  # nothing else (another profile or a backup) still points to it.
  local old_certs=()
  [[ -n ${OVPN_JSON:-}${WIFI_JSON:-} ]] && mapfile -t old_certs < <(vpn_cert_files "$uuid"; wifi_cert_files "$uuid")
  [[ -n ${OVPN_JSON:-} ]] && apply_ovpn "$uuid" "$OVPN_JSON"
  [[ -n ${WIFI_JSON:-} ]] && apply_wifi "$uuid" "$WIFI_JSON"
  ((${#old_certs[@]})) && delete_unused_certs "${old_certs[@]}"
  prune_backups "$uuid"
  # Also when only the DNS changed (e.g. DNS servers added under IPv4).
  if $is_wg; then
    wg_dns_sync "$uuid"
    full_after=$(wg_reconnect_key "$uuid")
    [[ $full_before != "$full_after" ]] && mode=reconnect
  fi
  reapply_if_active "$uuid" $mode
  case $? in
  0) jq -cn --arg b "$file" '{ok:true, code:(if $b == "" then "saved_nobackup" else "saved" end), arg:"", backup:$b}' ;;
  2) jq -cn --arg b "$file" '{ok:true, code:"saved_vpn_reconnect", arg:"", backup:$b, reconnect:true}' ;;
  3) fail needs_server_check_saved ;;
  *) fail saved_not_reactivated "$file" ;;
  esac
}

# What a VPN asks for on every connection (one word per line): "password" (username
# and password), "keypass" (private key password) and/or "proxypass" (HTTP proxy
# password). Takes nmcli's vpn.data.
vpn_asks() {
  local v=$1
  [[ $v =~ connection-type\ =\ [a-z-]*password && $v =~ (^|,\ )password-flags\ =\ 2 ]] && echo password
  [[ $v =~ (^|,\ )cert-pass-flags\ =\ 2 && ! $v =~ connection-type\ =\ password(,|$) ]] && echo keypass
  [[ $v =~ (^|,\ )http-proxy-password-flags\ =\ 2 && $v =~ proxy-type\ =\ http(,|$) ]] && echo proxypass
  return 0
}

# A VPN that didn't connect: the reason, read from the OpenVPN log since $1 (epoch).
# $2 = nmcli output. Always ends with fail.
vpn_fail() {
  local log code arg
  log=$(journalctl --since "@$1" --no-pager -o cat -t nm-openvpn -t nm-openvpn-service 2>/dev/null | tail -300)
  IFS=$'\t' read -r code arg < <(vpn_reason "$log" "$2")
  fail "$code" "$arg"
}

# Reason for a failure, from the OpenVPN log ($1) and the nmcli output ($2).
# Prints "code<TAB>argument". Order matters: a rejected certificate also
# ends in "TLS handshake failed", and a code request comes inside an AUTH_FAILED.
vpn_reason() {
  local log=$1 nmout=$2 text
  if grep -qE "CRV1|Received challenge|More secrets required" <<<"$log"; then
    text=$(sed -n "s/.*Received challenge '\(.*\)' for state.*/\1/p" <<<"$log" | tail -1)
    # Without that line: the text comes at the end of "CRV1:flags:state:user:text".
    [[ -z $text ]] && text=$(grep -o 'CRV1:[^:]*:[^:]*:[^:]*:.*' <<<"$log" | tail -1 | cut -d: -f5- | sed 's/["'"'"']*$//')
    printf 'vpn_challenge\t%s\n' "$text"; return
  fi
  if grep -q "AUTH_FAILED" <<<"$log"; then printf 'bad_credentials\t\n'; return; fi
  if grep -qiE "private key password verification failed|Cannot load private key|bad decrypt" <<<"$log"; then printf 'bad_keypass\t\n'; return; fi
  if grep -qiE "certificate verify failed|certificate (has )?expired|VERIFY ERROR" <<<"$log"; then printf 'vpn_cert_failed\t\n'; return; fi
  if grep -qiE "cannot locate HMAC|packet authentication failed|tls-crypt unwrapping failed" <<<"$log"; then printf 'vpn_tlsauth_failed\t\n'; return; fi
  if grep -qiE "RESOLVE: Cannot resolve|Name or service not known|Temporary failure in name resolution" <<<"$log"; then printf 'vpn_dns_failed\t\n'; return; fi
  if grep -qiE "Connection refused|Network is unreachable|No route to host" <<<"$log"; then printf 'vpn_unreachable\t\n'; return; fi
  if grep -qE "TLS key negotiation failed|TLS handshake failed" <<<"$log"; then printf 'vpn_tls_failed\t\n'; return; fi
  text=$(sed -n 's/.*Options error: //p' <<<"$log" | grep -v '^Please correct' | head -1)
  if [[ -n $text ]]; then printf 'vpn_options\t%s\n' "$text"; return; fi
  if grep -qiE "secrets were required" <<<"$nmout"; then printf 'bad_credentials\t\n'; return; fi
  if grep -qi "No valid secrets" <<<"$nmout"; then printf 'vpn_no_secrets\t\n'; return; fi
  # nmcli message: the error line (the last one is usually just a journalctl hint).
  printf 'nmcli\t%s\n' "$(grep -m1 -i 'error' <<<"$nmout" || tail -1 <<<"$nmout")"
}

# Reconnects a "vpn"-type VPN. In "always ask" there are no credentials to do it
# alone: returns 2 and the panel asks for them ("Connect to ..." dialog).
vpn_reconnect() {
  local vdata
  vdata=$(nmcli -g vpn.data connection show "$1" 2>/dev/null)
  [[ -n $(vpn_asks "$vdata") ]] && return 2
  nmcli --wait 60 connection up "$1" >/dev/null 2>&1 || return 1
}

conn_backups() {
  valid_uuid "$1"
  local f
  for f in "$BACKUP_DIR/$1"-*.json; do [[ -f $f ]] && jq -c --arg f "$f" '{file:$f, time:.time}' "$f"; done | jq -cs 'sort_by(.time, .file) | reverse | {ok:true, backups:.}'
}

conn_restore() {
  local file=$1 uuid args=()
  [[ $file == "$BACKUP_DIR"/*.json && -f $file ]] || fail invalid_backup
  local data
  data=$(<"$file")
  uuid=$(jq -r .uuid <<<"$data")
  valid_uuid "$uuid"
  # The current settings are backed up first, so a restore can be undone too.
  BACKUP_NO_PRUNE=1 backup "$uuid" >/dev/null || fail backup_failed
  mapfile -d '' -t args < <(jq -j '.fields | to_entries[] | (.key, "\u0000", (if .value == "--" then "" else .value end), "\u0000")' <<<"$data")
  local i filtered=()
  for ((i = 0; i < ${#args[@]}; i += 2)); do
    editable "${args[i]}" && filtered+=("${args[i]}" "${args[i + 1]}")
  done
  local out
  out=$(nmcli connection modify "$uuid" "${filtered[@]}" 2>&1) || fail nmcli "$out"
  # OpenVPN: restores the backup's vpn.data, keeping the current credentials (username
  # and password mode), which are changed separately ("Change credentials").
  if jq -e '.vpnData != null' >/dev/null 2>&1 <<<"$data"; then
    local cur k v joined=""
    cur=$(vpn_data_json "$uuid")
    while IFS= read -r -d '' k && IFS= read -r -d '' v; do
      joined+="${joined:+, }$k = $(vpn_escape "$v")"
    done < <(jq -j --argjson cur "$cur" '.vpnData + ($cur | with_entries(select(.key == "username" or .key == "password-flags")))
      | to_entries[] | (.key, "\u0000", .value, "\u0000")' <<<"$data")
    out=$(nmcli connection modify "$uuid" vpn.data "$joined" 2>&1) || fail nmcli "$out"
  fi
  if jq -e '.wifiSec != null' >/dev/null 2>&1 <<<"$data"; then
    apply_wifi "$uuid" "$(jq -c '{set: .wifiSec}' <<<"$data")"
  fi
  if jq -e '.wg != null' >/dev/null 2>&1 <<<"$data"; then
    out=$(jq -c '.wg | .peers |= map(. + {origKey: .publicKey, psk: "keep"})' <<<"$data" | "$WGTOOL" write "$uuid" 2>/dev/null) ||
      { printf '%s\n' "$out"; exit 1; }
    wg_dns_sync "$uuid"
    # Restoring may change "all traffic through the tunnel": reconnect (see reapply_if_active).
    prune_backups "$uuid"
    reapply_if_active "$uuid" reconnect || fail restored_not_reactivated   # (WireGuard: never 3)
    ok restored
    exit 0
  fi
  prune_backups "$uuid"
  reapply_if_active "$uuid"
  case $? in
  0) ok restored ;;
  2) jq -cn '{ok:true, code:"restored_vpn_reconnect", arg:"", reconnect:true}' ;;
  3) fail needs_server_check_saved ;;
  *) fail restored_not_reactivated ;;
  esac
}

# Request on stdin (1 JSON line; never on the command line, where other processes
# would see the password): {password, hidden, security, eap:{method, phase2, identity,
# anonymous, systemCa, ca, domain}}. "hidden" and "security" are for hidden networks
# (they don't show up in scans); "eap" for enterprise networks (802.1X).
wifi_connect() {
  local ssid=$1 pw="" dev sec="" uuid="" out created=0 req="" hidden=false secret_key=802-11-wireless-security.psk new_ca=""
  # An SSID is at most 32 bytes (not characters: "ç" takes two).
  [[ -n $ssid ]] && (($(printf '%s' "$ssid" | wc -c) <= 32)) || fail invalid_ssid
  [[ -t 0 ]] || IFS= read -r -n 16384 req || true
  [[ -z $req ]] || jq -e 'type == "object"' <<<"$req" >/dev/null 2>&1 || fail invalid_argument
  pw=$(jq -r '.password // "" | strings' <<<"${req:-{\}}")
  [[ $pw != *$'\n'* ]] || fail invalid_argument
  [[ $(jq -r '.hidden // false' <<<"${req:-{\}}") == true ]] && hidden=true
  dev=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="wifi"{print $1; exit}')
  [[ -n $dev ]] || fail no_wifi_card

  # Is there already a saved connection for this SSID? Use it.
  # Several profiles for the same network: the one used most recently wins.
  for uuid in $(nmcli -t -f TIMESTAMP,UUID,TYPE connection show | awk -F: '$3=="802-11-wireless"{print $1, $2}' | sort -rn | cut -d' ' -f2); do
    [[ $(nm_get 802-11-wireless.ssid "$uuid") == "$ssid" ]] && break
    uuid=""
  done

  # Saved enterprise profile: the new password (if any) is the 802.1X one.
  if [[ -n $uuid && $(nmcli -g 802-11-wireless-security.key-mgmt connection show "$uuid" 2>/dev/null) == wpa-eap ]]; then
    secret_key=802-1x.password
    # A saved PEAP/TTLS profile that doesn't check the server (e.g. made by an older
    # version or another tool) is fixed in the editor first, with or without a new password.
    wifi_activation_ok "$uuid" || fail needs_server_check_saved
  fi
  if [[ -z $uuid ]]; then
    local km
    if $hidden; then
      # Hidden network: the security type comes from the request (there is no beacon to read it from).
      km=$(jq -r '.security // "open"' <<<"$req")
      [[ $km =~ ^(open|wpa-psk|sae|wpa-eap)$ ]] || fail invalid_value security
    else
      sec=$(nmcli -t -f SSID,SECURITY device wifi list --rescan no 2>/dev/null | while IFS= read -r line; do
        mapfile -d '' -t f < <(split_terse "$line"); [[ ${f[0]} == "$ssid" ]] && { echo "found:${f[1]:-}"; break; }; done)
      [[ $sec == found:* ]] || fail network_not_found
      sec=${sec#found:}
      [[ $sec == *WEP* ]] && fail wep_unsupported
      # WPA3 only → SAE; WPA2 or mixed → WPA-PSK (the most compatible).
      if [[ $sec == *802.1X* ]]; then km=wpa-eap
      elif [[ -z $sec || $sec == "--" ]]; then km=open
      elif [[ $sec == *WPA3* && $sec != *WPA2* && $sec != *WPA1* ]]; then km=sae
      else km=wpa-psk; fi
    fi
    # autoconnect off until the first connection succeeds: otherwise NetworkManager
    # tries the new profile right away, still without a password, and asks the
    # registered agents (e.g. nm-applet) for it, which pop dialogs over the panel.
    local args=(type wifi con-name "$ssid" ifname "$dev" ssid "$ssid" connection.autoconnect no)
    $hidden && args+=(802-11-wireless.hidden yes)
    case $km in
    wpa-psk | sae)
      [[ -n $pw ]] || fail needs_password
      wifi_psk_ok "$pw" || fail wifi_password_length
      args+=(wifi-sec.key-mgmt "$km") ;;
    wpa-eap)
      # Enterprise: PEAP or TTLS with username and password (with certificates,
      # TLS, it is created and completed in the editor).
      local m p2 id anon dom ca sysca
      m=$(jq -r '.eap.method // "peap"' <<<"$req"); p2=$(jq -r '.eap.phase2 // "mschapv2"' <<<"$req")
      id=$(jq -r '.eap.identity // ""' <<<"$req"); anon=$(jq -r '.eap.anonymous // ""' <<<"$req")
      dom=$(jq -r '.eap.domain // ""' <<<"$req"); ca=$(jq -r '.eap.ca // ""' <<<"$req")
      sysca=$(jq -r '.eap | if has("systemCa") then .systemCa else true end' <<<"$req")   # ("false // true" would give true)
      [[ $m == peap || $m == ttls ]] || fail invalid_value eap
      wifi_valid phase2 "$p2" && [[ -n $p2 ]] || fail invalid_value phase2
      [[ -n $id ]] && wifi_valid identity "$id" || fail invalid_value identity
      wifi_valid anonymous "$anon" || fail invalid_value anonymous
      wifi_valid domain "$dom" || fail invalid_value domain
      wifi_valid ca "$ca" || fail invalid_value ca
      # The password only goes to a server that proves who it is: a certificate
      # for this domain, signed by an authority the system trusts or by the
      # network's own CA. Without both, a fake access point could get it.
      [[ -n ${dom// /} && ($sysca == true || -n $ca) ]] || fail needs_server_check
      [[ -n $pw ]] || fail needs_password
      args+=(wifi-sec.key-mgmt wpa-eap 802-1x.eap "$m" 802-1x.phase2-auth "$p2" 802-1x.identity "$id")
      args+=(802-1x.domain-suffix-match "$dom")
      [[ -n $anon ]] && args+=(802-1x.anonymous-identity "$anon")
      if [[ -n $ca ]]; then
        new_ca=$(wifi_store_cert "$ssid" ca "$ca") || fail save_failed ca
        args+=(802-1x.ca-cert "$new_ca")
      fi
      [[ $sysca == true ]] && args+=(802-1x.system-ca-certs yes)
      secret_key=802-1x.password ;;
    esac
    out=$(nmcli connection add "${args[@]}" 2>&1) || { [[ -n $new_ca ]] && rm -f -- "$new_ca"; fail nmcli "$out"; }
    uuid=$(grep -oE '[0-9a-f-]{36}' <<<"$out" | head -1)
    created=1
  fi

  # Activate while watching the device state live. With a wrong password
  # NetworkManager loops (asks for authentication, retries with the same
  # password, ...) and nmcli doesn't fail right away; so we detect the 2nd
  # authentication request and stop there.
  # The device monitor's output comes through a FIFO inside a private directory
  # (mktemp -d, mode 0700). Every step is checked, and the FIFO is opened
  # read-write, which never blocks: nothing can stall before the deadline starts.
  local log="" tdir="" mon up mfd="" line auth=0 result="" deadline
  if ! { tdir=$(mktemp -d) && log=$tdir/up.log && mkfifo -m 600 "$tdir/monitor" && exec {mfd}<>"$tdir/monitor"; } 2>/dev/null; then
    [[ -n $tdir ]] && rm -rf -- "$tdir"
    if ((created)); then
      nmcli connection delete "$uuid" >/dev/null 2>&1
      [[ -n $new_ca ]] && delete_unused_certs "$new_ca"
    fi
    fail save_failed tmp
  fi
  nmcli device monitor "$dev" >"$tdir/monitor" 2>/dev/null &
  mon=$!
  if [[ -n $pw ]]; then
    nmcli --wait 40 connection up "$uuid" passwd-file <(printf '%s:%s\n' "$secret_key" "$pw") >"$log" 2>&1 &
  else
    nmcli --wait 40 connection up "$uuid" >"$log" 2>&1 &
  fi
  up=$!
  pw=""   # no longer needed
  deadline=$((SECONDS + 40))
  while ((SECONDS < deadline)); do
    if IFS= read -r -t 1 -u "$mfd" line; then
      case $line in
      *"need auth"*)
        ((auth++))
        # New profile: the 1st request is the normal one (no password yet); the 2nd means a wrong password.
        # Saved profile without a new password: the 1st already means the saved password is wrong.
        if ((auth >= 2 || (created == 0 && auth >= 1))); then result=badpw; break; fi ;;
      *": connected"*) result=ok; break ;;
      esac
    fi
    if ! kill -0 "$up" 2>/dev/null; then
      wait "$up" && result=ok || result=fail
      break
    fi
  done
  [[ -n $result ]] || result=timeout
  kill "$mon" 2>/dev/null; exec {mfd}<&-
  if [[ $result != ok ]]; then
    kill "$up" 2>/dev/null
    nmcli connection down "$uuid" >/dev/null 2>&1
  fi
  wait "$up" 2>/dev/null
  out=$(cat "$log"); rm -rf -- "$tdir"

  case $result in
  ok)
    ((created)) && nmcli connection modify "$uuid" connection.autoconnect yes >/dev/null 2>&1
    ok connected_to "$ssid" ;;
  *)
    # New network that failed: don't leave a useless profile (or the wrong password) saved.
    if ((created)); then
      nmcli connection delete "$uuid" >/dev/null 2>&1
      [[ -n $new_ca ]] && delete_unused_certs "$new_ca"
    fi
    [[ $result == badpw ]] && fail bad_password
    [[ $result == timeout ]] && fail timeout
    grep -qiE "secrets were required|802-1x|psk" <<<"$out" && fail bad_password
    grep -qiE "no suitable device|not available" <<<"$out" && fail wifi_unavailable
    fail nmcli "$(tail -1 <<<"$out")" ;;
  esac
}

# ---------- Wi-Fi security ("wifi:<name>" keys in the editor) ----------
# Name in the editor -> NetworkManager property. "security" is key-mgmt
# ("open" = open network, without 802-11-wireless-security).
declare -A WIFI_KEYS=(
  [security]=802-11-wireless-security.key-mgmt [eap]=802-1x.eap [phase2]=802-1x.phase2-auth
  [identity]=802-1x.identity [anonymous]=802-1x.anonymous-identity [domain]=802-1x.domain-suffix-match
  [systemca]=802-1x.system-ca-certs [ca]=802-1x.ca-cert [clientcert]=802-1x.client-cert [privkey]=802-1x.private-key
)
WIFI_FILES=" ca clientcert privkey "

# 802.1X files of a Wi-Fi connection that are inside CERT_DIR.
wifi_cert_files() {
  [[ $(nmcli -g connection.type connection show "$1" 2>/dev/null) == 802-11-wireless ]] || return 0
  nmcli -g 802-1x.ca-cert,802-1x.client-cert,802-1x.private-key connection show "$1" 2>/dev/null |
    sed 's|^file://||' | grep -F "$CERT_DIR/" || true
}

# What the editor needs: security, 802.1X, certificates and which secrets are saved.
wifi_sec_json() {
  local uuid=$1 k v data="{}" certs="{}" km
  km=$(nmcli -g 802-11-wireless-security.key-mgmt connection show "$uuid" 2>/dev/null)
  for k in "${!WIFI_KEYS[@]}"; do
    [[ $k != security && $km != wpa-eap ]] && continue
    v=$(nm_get "${WIFI_KEYS[$k]}" "$uuid")
    v=${v#file://}
    [[ $k == security && -z $v ]] && v=open
    data=$(jq -c --arg k "$k" --arg v "$v" '. + {($k):$v}' <<<"$data")
    if [[ $WIFI_FILES == *" $k "* && -n $v ]]; then
      certs=$(jq -c --arg k "$k" --argjson i "$(cert_info_json "$v")" '. + {($k):$i}' <<<"$certs")
    fi
  done
  # Which secrets are saved (only whether they exist; the values don't leave here).
  local psk=false pw=false kp=false
  [[ -n $(nmcli -s -g 802-11-wireless-security.psk connection show "$uuid" 2>/dev/null) ]] && psk=true
  if [[ $km == wpa-eap ]]; then
    [[ -n $(nmcli -s -g 802-1x.password connection show "$uuid" 2>/dev/null) ]] && pw=true
    [[ -n $(nmcli -s -g 802-1x.private-key-password connection show "$uuid" 2>/dev/null) ]] && kp=true
  fi
  jq -cn --argjson data "$data" --argjson certs "$certs" --argjson psk "$psk" --argjson pw "$pw" --argjson kp "$kp" \
    '{data:$data, certs:$certs, pskSaved:$psk, passwordSaved:$pw, keyPassSaved:$kp}'
}

# Copies a chosen 802.1X file into CERT_DIR (owner-only) and prints the new path.
wifi_store_cert() {
  local name ext dest
  name=$(printf '%s' "$1" | tr -c 'A-Za-z0-9._\n-' '-' | tr -d '\n' | head -c 40)
  [[ -n $name ]] || name=wifi
  ext=${3##*.}; [[ $ext =~ ^[A-Za-z0-9]{1,5}$ && $ext != "$3" ]] || ext=pem
  mkdir -p "$CERT_DIR/802-1x" || return 1
  dest="$CERT_DIR/802-1x/$name-$2-$(date +%Y%m%d%H%M%S%N).$ext"
  install -m 600 -- "$3" "$dest" || return 1
  printf '%s\n' "$dest"
}

# PEAP and TTLS send a password to the server. They are only accepted when the
# server must prove who it is: a domain to match its certificate, and a trust
# anchor (the system's authorities or the network's own CA). Arguments: EAP
# method(s), domain, system-ca-certs (yes/no), CA file.
wifi_server_checked() {
  [[ ,$1, == *,peap,* || ,$1, == *,ttls,* ]] || return 0
  [[ -n ${2// /} && ($3 == yes || -n $4) ]]
}

wifi_profile_checks_server() {
  local dom
  dom=$(nm_get 802-1x.domain-suffix-match "$1")
  [[ -n $dom ]] || dom=$(nm_get 802-1x.domain-match "$1")
  wifi_server_checked "$(nm_get 802-1x.eap "$1")" "$dom" "$(nm_get 802-1x.system-ca-certs "$1")" "$(nm_get 802-1x.ca-cert "$1")"
}

# May the plugin activate this connection? Everything except enterprise Wi-Fi
# (PEAP/TTLS) whose profile doesn't check the server.
wifi_activation_ok() {
  [[ $(nmcli -g connection.type connection show "$1" 2>/dev/null) == 802-11-wireless ]] || return 0
  [[ $(nmcli -g 802-11-wireless-security.key-mgmt connection show "$1" 2>/dev/null) == wpa-eap ]] || return 0
  wifi_profile_checks_server "$1"
}

wifi_valid() {
  local k=$1 v=$2
  case $k in
  security) [[ $v =~ ^(open|wpa-psk|sae|wpa-eap)$ ]] ;;
  eap) [[ $v =~ ^(peap|ttls|tls|pwd)$ ]] ;;
  phase2) [[ -z $v || $v =~ ^(mschapv2|pap|gtc|mschap|chap|md5)$ ]] ;;
  systemca) [[ $v == yes || $v == no ]] ;;
  ca | clientcert | privkey) [[ -z $v || ($v == /* && -f $v && -r $v && $(stat -c %s -- "$v") -le 1048576) ]] ;;
  identity | anonymous | domain) [[ ${#v} -le 255 && $v != *$'\n'* ]] ;;
  *) return 1 ;;
  esac
}

# New secrets: psk (8 to 63 characters, or 64 hex digits), 802.1X password and
# private key password (no line breaks).
wifi_psk_ok() { [[ ${#1} -ge 8 && ${#1} -le 63 ]] || [[ $1 =~ ^[0-9A-Fa-f]{64}$ ]]; }

# A Wi-Fi key's value once the request is applied: the new one, or the saved one.
wifi_after() {
  if jq -e --arg k "$2" '.set // {} | has($k)' <<<"$1" >/dev/null; then
    jq -r --arg k "$2" '.set[$k] | tostring' <<<"$1"
  else
    local v; v=$(nm_get "${WIFI_KEYS[$2]}" "$3"); printf '%s\n' "${v#file://}"
  fi
}

# Validates the request before touching the profile (and before the backup).
wifi_check() {
  local uuid=$1 json=$2 k v sec
  jq -e 'type == "object"' <<<"$json" >/dev/null 2>&1 || fail invalid_argument
  while IFS= read -r -d '' k && IFS= read -r -d '' v; do
    [[ -n ${WIFI_KEYS[$k]:-} ]] || fail not_editable "$k"
    wifi_valid "$k" "$v" || fail invalid_value "$k"
  done < <(jq -j '.set // {} | to_entries[] | (.key, "\u0000", (.value | tostring), "\u0000")' <<<"$json")
  v=$(jq -r '.secrets.psk // ""' <<<"$json")
  [[ -z $v ]] || wifi_psk_ok "$v" || fail wifi_password_length
  sec=$(jq -r '.set.security // ""' <<<"$json")
  # Enterprise with a password (PEAP/TTLS): the resulting profile must check the server.
  local f_sec f_eap f_dom f_sys f_ca
  f_sec=$(wifi_after "$json" security "$uuid"); [[ -n $f_sec ]] || f_sec=open
  if [[ $f_sec == wpa-eap ]]; then
    f_eap=$(wifi_after "$json" eap "$uuid"); f_dom=$(wifi_after "$json" domain "$uuid")
    jq -e '.set // {} | has("domain")' <<<"$json" >/dev/null || [[ -n $f_dom ]] || f_dom=$(nm_get 802-1x.domain-match "$uuid")
    f_sys=$(wifi_after "$json" systemca "$uuid"); f_ca=$(wifi_after "$json" ca "$uuid")
    wifi_server_checked "$f_eap" "$f_dom" "$f_sys" "$f_ca" || fail needs_server_check
  fi
  # Switching to WPA/WPA3 Personal with no saved or new password: it couldn't connect.
  if [[ $sec == wpa-psk || $sec == sae ]] && [[ -z $v ]] &&
    [[ -z $(nmcli -s -g 802-11-wireless-security.psk connection show "$uuid" 2>/dev/null) ]]; then
    fail needs_password
  fi
  return 0
}

# Saves the security: type (key-mgmt), 802.1X and secrets.
apply_wifi() {
  local uuid=$1 json=$2 k v args=() out sec dest name
  sec=$(jq -r '.set.security // ""' <<<"$json")
  name=$(nmcli -g connection.id connection show "$uuid" 2>/dev/null | head -1 | tr -c 'A-Za-z0-9._\n-' '-' | tr -d '\n' | head -c 40)
  [[ -n $name ]] || name=wifi
  while IFS= read -r -d '' k && IFS= read -r -d '' v; do
    [[ $k == security ]] && continue
    if [[ $WIFI_FILES == *" $k "* && -n $v && $v != "$CERT_DIR"/* ]]; then
      dest=$(wifi_store_cert "$name" "$k" "$v") || fail save_failed "$k"
      v=$dest
    fi
    args+=("${WIFI_KEYS[$k]}" "$v")
  done < <(jq -j '.set // {} | to_entries[] | (.key, "\u0000", (.value | tostring), "\u0000")' <<<"$json")
  # Open network: no security and no 802.1X.
  if [[ $sec == open ]]; then
    nmcli connection modify "$uuid" remove 802-11-wireless-security >/dev/null 2>&1
    nmcli connection modify "$uuid" remove 802-1x >/dev/null 2>&1
  elif [[ -n $sec || ${#args[@]} -gt 0 ]]; then
    [[ -n $sec ]] && args=(802-11-wireless-security.key-mgmt "$sec" "${args[@]}")
    out=$(nmcli connection modify "$uuid" "${args[@]}" 2>&1) || fail nmcli "$out"
    # No longer enterprise: the 802.1X setting is of no use.
    [[ -n $sec && $sec != wpa-eap ]] && nmcli connection modify "$uuid" remove 802-1x >/dev/null 2>&1
  fi
  if jq -e '.secrets // {} | length > 0' <<<"$json" >/dev/null 2>&1; then
    out=$(jq -c '.secrets' <<<"$json" | "$WIFITOOL" secrets "$uuid" 2>/dev/null) || { printf '%s\n' "$out"; exit 1; }
  fi
  return 0
}

# Cancels the connection in progress to a network (by name): the wifi-connect that was
# waiting sees the connection drop and deletes the new profile it had created.
wifi_cancel() {
  local ssid=$1 u t st
  [[ -n $ssid ]] || fail invalid_ssid
  while IFS=: read -r u t st; do
    [[ $t == 802-11-wireless && $st == activating ]] || continue
    [[ $(nm_get 802-11-wireless.ssid "$u") == "$ssid" ]] || continue
    nmcli connection down "$u" >/dev/null 2>&1
  done < <(nmcli -t -f UUID,TYPE,STATE connection show --active 2>/dev/null)
  ok connect_cancelled
}

backup_delete() {
  local file=$1
  [[ $file == "$BACKUP_DIR"/*.json && $file != *..* && -f $file ]] || fail invalid_backup
  rm -f -- "$file" && ok backup_deleted
}

# New wired profile, bound to the card, with DHCP. Doesn't connect by itself (so it
# doesn't take over from the profile already in use); change that in the editor.
eth_add() {
  local dev=$1 name=$2 out uuid
  valid_dev "$dev"
  [[ $(nmcli -g GENERAL.TYPE device show "$dev" 2>/dev/null) == ethernet ]] || fail invalid_device "$dev"
  [[ -n $name && ${#name} -le 64 && $name != *[$'\n\r\t']* ]] || fail invalid_argument name
  out=$(nmcli connection add type ethernet ifname "$dev" con-name "$name" connection.autoconnect no 2>&1) || fail nmcli "$out"
  uuid=$(grep -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' <<<"$out" | head -1)
  jq -cn --arg n "$name" --arg u "$uuid" '{ok:true, code:"profile_added", arg:$n, uuid:$u}'
}

# A wired profile can only be deleted if it isn't active and every card it can be
# used on keeps at least one other profile (otherwise it would have none).
# Profiles of a card that is no longer plugged in can always be deleted.
eth_check_delete() {
  local uuid=$1 iface st d u t i n cards=()
  [[ $(nmcli -g connection.type connection show "$uuid" 2>/dev/null) == 802-3-ethernet ]] || return 0
  iface=$(nmcli -g connection.interface-name connection show "$uuid" 2>/dev/null)
  [[ -n $iface && ! -e /sys/class/net/$iface ]] && return 0
  st=$(nmcli -g GENERAL.STATE connection show "$uuid" 2>/dev/null)
  [[ -n $st ]] && fail profile_active
  if [[ -n $iface ]]; then cards=("$iface")
  else mapfile -t cards < <(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="ethernet"{print $1}'); fi
  for d in "${cards[@]}"; do
    n=0
    while IFS=: read -r u t; do
      [[ $t == 802-3-ethernet && $u != "$uuid" ]] || continue
      i=$(nmcli -g connection.interface-name connection show "$u" 2>/dev/null)
      [[ -z $i || $i == "$d" ]] && n=$((n + 1))
    done < <(nmcli -t -f UUID,TYPE connection show 2>/dev/null)
    ((n > 0)) || fail last_profile "$d"
  done
}

settings_get() { jq -cn --argjson m "$(max_backups)" '{ok:true, maxBackups:$m}'; }

settings_set() {
  local key=$1 value=$2 cur uuid
  [[ $key == maxBackups ]] || fail unknown_setting "$key"
  [[ $value =~ ^[0-9]+$ ]] && ((value <= 100)) || fail invalid_argument "0-100"
  mkdir -p "$(dirname "$SETTINGS_FILE")"
  cur=$(cat "$SETTINGS_FILE" 2>/dev/null || echo '{}')
  # A settings file that isn't valid JSON (edited by hand) starts over.
  jq -e 'type == "object"' <<<"${cur:-{\}}" >/dev/null 2>&1 || cur='{}'
  jq --argjson v "$value" '.maxBackups = $v' <<<"$cur" >"$SETTINGS_FILE.tmp" && mv -f -- "$SETTINGS_FILE.tmp" "$SETTINGS_FILE" ||
    { rm -f -- "$SETTINGS_FILE.tmp"; fail save_failed settings; }
  # Apply the new limit to the existing backups right away.
  local f
  for uuid in $(for f in "$BACKUP_DIR"/*.json; do [[ -f $f ]] && basename -- "$f"; done | grep -oE '^[0-9a-f-]{36}' | sort -u); do
    prune_backups "$uuid"
  done
  settings_get
}

# ---------- VPN ----------
# Supported types and the package each needs (WireGuard comes with NetworkManager).
VPN_TYPES=(wireguard openvpn)
vpn_pkg() {
  case $1 in
  wireguard) echo "" ;;
  openvpn) echo networkmanager-openvpn ;;
  *) return 1 ;;
  esac
}

vpn_installed() {
  local pkg
  pkg=$(vpn_pkg "$1") || return 1
  if [[ -z $pkg ]]; then
    [[ -d /sys/module/wireguard ]] || modinfo wireguard >/dev/null 2>&1
  else
    pacman -Q "$pkg" >/dev/null 2>&1
  fi
}

vpn_types() {
  local t inst
  for t in "${VPN_TYPES[@]}"; do
    vpn_installed "$t" && inst=true || inst=false
    jq -cn --arg id "$t" --arg pkg "$(vpn_pkg "$t")" --argjson installed "$inst" '{id:$id, package:$pkg, installed:$installed}'
  done | jq -cs '{ok:true, types:.}'
}

# Installs in a visible terminal, where the system asks for the administrator
# password; the panel checks again by itself when the package shows up.
vpn_install() {
  local pkg
  pkg=$(vpn_pkg "${1:-}") || fail unknown_vpn_type "${1:-}"
  if vpn_installed "$1"; then ok already_installed "$pkg"; exit 0; fi
  command -v omarchy-launch-floating-terminal-with-presentation >/dev/null || fail missing_tool omarchy-launch-floating-terminal-with-presentation
  setsid -f "${USER_ENV[@]}" omarchy-launch-floating-terminal-with-presentation "omarchy pkg add $pkg" >/dev/null 2>&1 </dev/null
  ok install_started "$pkg"
}

vpn_pick() {
  command -v omarchy-file-select >/dev/null || fail missing_tool omarchy-file-select
  local file rc
  # No filter: there are .conf, .ovpn, .wg, .txt or extensionless configs; the type comes from the content.
  file=$("${USER_ENV[@]}" omarchy-file-select --title "VPN" 2>/dev/null | head -1); rc=$?
  [[ -n $file ]] || { ((rc == 2)) && fail picker_failed; ok picked ""; exit 0; }
  ok picked "$file"
}

# Type from the content (".conf" can be WireGuard or OpenVPN).
vpn_type_of_file() {
  if grep -qiE '^\s*\[Interface\]' -- "$1" && grep -qiE '^\s*PrivateKey\s*=' -- "$1"; then
    echo wireguard
  elif grep -qiE '^\s*(client|remote|dev\s+(tun|tap)|<ca>|tls-client)\b' -- "$1"; then
    echo openvpn
  else
    return 1
  fi
}

vpn_import() {
  local file=${1:-} type name tmp="" out uuid needs_auth=false
  [[ -f $file && -r $file ]] || fail file_not_found "$file"
  (($(stat -c %s -- "$file") <= 1048576)) || fail file_too_big
  grep -qI . -- "$file" || fail invalid_vpn_file     # binary (e.g. .zip)
  type=$(vpn_type_of_file "$file") || fail invalid_vpn_file
  vpn_installed "$type" || fail vpn_not_installed "$type"
  name=$(basename -- "$file"); [[ $name == *.* ]] && name=${name%.*}
  # wg-quick directives NetworkManager ignores when importing (to warn about).
  local ignored='[]'
  [[ $type == wireguard ]] && ignored=$(grep -oiE '^\s*(PreUp|PostUp|PreDown|PostDown|Table|SaveConfig)\s*=' -- "$file" |
    tr -d ' \t=' | sort -u | jq -Rcs 'split("\n") | map(select(. != ""))')
  if [[ $type == wireguard ]]; then
    # The file name becomes the interface name: at most 15 characters,
    # only letters, digits, "-" and "_", and NetworkManager wants a ".conf".
    # If it doesn't fit, a temporary copy with the right name is imported.
    if [[ ! $name =~ ^[A-Za-z0-9_-]{1,15}$ || ${file,,} != *.conf ]]; then
      name=$(tr -c 'A-Za-z0-9_-' '-' <<<"$name" | head -c 15 | sed 's/-*$//')
      [[ -n $name ]] || name=wg0
      # The copy holds the private key: private from the start (umask), and
      # removed even if the script stops halfway (trap).
      tmp=$(mktemp -d) || fail save_failed tmp
      # (The path is fixed into the trap now: $tmp is local and gone at exit.)
      # shellcheck disable=SC2064
      trap "rm -rf -- '$tmp'" EXIT
      trap 'exit 1' INT TERM HUP   # a signal also goes through the EXIT trap
      (umask 077 && cp -- "$file" "$tmp/$name.conf") || fail save_failed tmp
      file="$tmp/$name.conf"
    fi
  else
    # (The original is imported: certificates in separate files are paths relative to it.)
    # "auth-user-pass" without a file: the server asks for username and password.
    grep -qE '^\s*auth-user-pass\s*$' -- "$file" && needs_auth=true
  fi
  out=$(nmcli connection import type "$type" file "$file" 2>&1)
  local rc=$?
  [[ -n $tmp ]] && rm -rf -- "$tmp"
  ((rc == 0)) || fail nmcli "$(tail -1 <<<"$out")"
  uuid=$(grep -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' <<<"$out" | head -1)
  [[ -n $uuid ]] || fail nmcli "$out"
  # Importing must not connect the VPN or make it connect by itself at boot.
  nmcli connection modify "$uuid" connection.autoconnect no >/dev/null 2>&1
  nmcli -t -f UUID connection show --active | grep -qx "$uuid" && nmcli connection down "$uuid" >/dev/null 2>&1
  # Profile name without the extension (".ovpn", ".txt"...), as the user knows it.
  [[ $type == openvpn && -n $name && $(nm_get connection.id "$uuid") != "$name" ]] &&
    nmcli connection modify "$uuid" connection.id "$name" >/dev/null 2>&1
  # Without "redirect-gateway" in the file, the VPN only serves its own networks: turn off
  # "All traffic through the tunnel" (never-default). Without this NetworkManager would
  # make it the system default route anyway. (If the server pushes it, it is ignored;
  # just turn the option on in the editor.)
  local never_default=false
  if [[ $type == openvpn ]] && ! grep -qiE '^\s*redirect-gateway' -- "$file"; then
    nmcli connection modify "$uuid" ipv4.never-default yes ipv6.never-default yes >/dev/null 2>&1 && never_default=true
  fi
  # By default the password isn't saved: it is asked on every connection (memory only).
  if [[ $type == openvpn ]]; then
    nmcli connection modify "$uuid" -vpn.data username >/dev/null 2>&1
    nmcli connection modify "$uuid" +vpn.data "password-flags = 2" >/dev/null 2>&1
    nmcli -g vpn.data connection show "$uuid" 2>/dev/null | grep -qE 'connection-type = [a-z-]*password' && needs_auth=true
  fi
  # WireGuard: DNS according to the tunnel (see wg_dns_sync).
  [[ $type == wireguard ]] && wg_dns_sync "$uuid"
  name=$(nm_get connection.id "$uuid")
  jq -cn --arg name "$name" --arg uuid "$uuid" --arg type "$type" --argjson needsAuth "$needs_auth" --argjson ignored "$ignored" --argjson neverDefault "$never_default" \
    '{ok:true, code:"vpn_imported", arg:$name, uuid:$uuid, vpnType:$type, needsAuth:$needsAuth, ignored:$ignored, neverDefault:$neverDefault}'
}

# WireGuard with all traffic through the tunnel (AllowedIPs with /0): the VPN DNS gets
# negative priority (-50), so lookups go only through it (no leaks).
# Only for families with DNS configured. The DNS servers and domains themselves are never
# changed (the ones in the imported file are meant to be used, split or full tunnel).
# When it no longer applies, sets 0 back (only if the value is the -50 we set).
# "true"/"false": some peer has 0.0.0.0/0 or ::/0 (empty if it couldn't be read).
wg_full_tunnel() {
  "$WGTOOL" read "$1" 2>/dev/null | jq -r '[.peers[]?.allowedIps[]? | select(endswith("/0"))] | length > 0'
}

# What, in WireGuard, requires reconnecting instead of applying live: all traffic
# through the tunnel (NM crash, see reapply_if_active) and the endpoints (changing server
# ends the session anyway; reconnecting leaves a clean state).
wg_reconnect_key() {
  "$WGTOOL" read "$1" 2>/dev/null | jq -c '{full: ([.peers[]?.allowedIps[]? | select(endswith("/0"))] | length > 0), endpoints: [.peers[]?.endpoint]}'
}

wg_dns_sync() {
  local uuid=$1 full fam dns prio want args=()
  full=$(wg_full_tunnel "$uuid")
  [[ -n $full ]] || return 0
  for fam in ipv4 ipv6; do
    dns=$(nmcli -g "$fam.dns" connection show "$uuid" 2>/dev/null)
    prio=$(nmcli -g "$fam.dns-priority" connection show "$uuid" 2>/dev/null)
    want=$prio
    if [[ $full == true && -n $dns ]]; then
      [[ $prio == 0 ]] && want=-50
    else
      [[ $prio == -50 ]] && want=0
    fi
    [[ $want != "$prio" ]] && args+=("$fam.dns-priority" "$want")
  done
  ((${#args[@]})) && nmcli connection modify "$uuid" "${args[@]}" >/dev/null 2>&1
  return 0
}

# Export a VPN: picks a folder and writes the configuration there (with keys).
# $1 = tool (wgtool.py / ovpntool.py), $2 = picker title, $3 = uuid.
vpn_export() {
  local tool=$1 title=$2 uuid=${3:-} dir rc
  valid_uuid "$uuid"
  command -v omarchy-file-select >/dev/null || fail missing_tool omarchy-file-select
  dir=$("${USER_ENV[@]}" omarchy-file-select --directory --title "$title" 2>/dev/null | head -1); rc=$?
  [[ -n $dir ]] || { ((rc == 2)) && fail picker_failed; ok picked ""; exit 0; }
  "$tool" export "$uuid" "$dir" 2>/dev/null
}

# ---------- OpenVPN ----------
# vpn.data options the panel can change, and the type of each one (for validation).
declare -A OVPN_KEYS=(
  [remote]=text [data-ciphers]=text [data-ciphers-fallback]=text [verify-x509-name]=text [tls-cipher]=text
  [proxy-server]=text [http-proxy-username]=text [cipher]=text [tls-remote]=text [local-ip]=text [remote-ip]=text
  [tunnel-mtu]=u16 [fragment-size]=u16 [ping]=int [ping-exit]=int [ping-restart]=int [connect-timeout]=int
  [reneg-seconds]=int [proxy-port]=port [keysize]=u16 [mssfix]=mssfix
  [float]=bool [remote-random]=bool [proxy-retry]=bool [allow-pull-fqdn]=bool
  [auth]=word [tls-version-min]=tlsver [tls-version-max]=tlsver [remote-cert-tls]=peer [ns-cert-type]=peer
  [ta-dir]=dir [static-key-direction]=dir [proxy-type]=proxy [compress]=compress [comp-lzo]=complzo [dev-type]=devtype
  [connection-type]=ctype [dev]=dev
  [ca]=file [cert]=file [key]=file [ta]=file [tls-crypt]=file [tls-crypt-v2]=file [static-key]=file [extra-certs]=file
)

# A connection's vpn.data as a JSON object (via D-Bus: without nmcli's escapes).
vpn_data_json() {
  local path
  path=$(busctl --json=short call org.freedesktop.NetworkManager /org/freedesktop/NetworkManager/Settings \
    org.freedesktop.NetworkManager.Settings GetConnectionByUuid s "$1" 2>/dev/null | jq -r '.data[0] // empty')
  [[ -n $path ]] || { echo '{}'; return; }
  busctl --json=short call org.freedesktop.NetworkManager "$path" \
    org.freedesktop.NetworkManager.Settings.Connection GetSettings 2>/dev/null | jq -c '.data[0].vpn.data.data // {}'
}

# Information about a certificate/key file: exists, expiry, who it belongs to,
# and whether the private key is password protected.
cert_info_json() {
  local f=$1 end="" subj="" expired=false enc=false
  [[ -f $f && -r $f ]] || { jq -cn --arg f "$f" '{file:$f, exists:false}'; return; }
  if grep -q 'BEGIN CERTIFICATE' -- "$f" 2>/dev/null; then
    end=$(openssl x509 -noout -enddate -in "$f" 2>/dev/null | sed 's/^notAfter=//')
    [[ -n $end ]] && end=$(date -u -d "$end" +%Y-%m-%d 2>/dev/null)
    # Only the name (CN): the full subject comes with escapes (e.g. "S.A.\\,") and is long.
    subj=$(openssl x509 -noout -subject -nameopt multiline,utf8 -in "$f" 2>/dev/null | sed -n 's/^ *commonName *= *//p' | head -1)
    openssl x509 -noout -checkend 0 -in "$f" >/dev/null 2>&1 || expired=true
  fi
  grep -qE 'ENCRYPTED' -- "$f" 2>/dev/null && enc=true
  jq -cn --arg f "$f" --arg end "$end" --arg subj "$subj" --argjson expired "$expired" --argjson enc "$enc" \
    '{file:$f, exists:true, expires:$end, subject:$subj, expired:($end != "" and $expired), encrypted:$enc}'
}

# Everything the OpenVPN editor needs: vpn.data, certificates, and the wired/Wi-Fi
# connections that bring this VPN up by themselves (their connection.secondaries).
ovpn_json() {
  local uuid=$1 data certs="{}" k f bases="[]" line b
  data=$(vpn_data_json "$uuid")
  for k in "${!OVPN_KEYS[@]}"; do
    [[ ${OVPN_KEYS[$k]} == file ]] || continue
    f=$(jq -r --arg k "$k" '.[$k] // empty' <<<"$data")
    [[ -n $f ]] && certs=$(jq -c --arg k "$k" --argjson i "$(cert_info_json "$f")" '. + {($k):$i}' <<<"$certs")
  done
  bases=$(while IFS=: read -r b t name; do
      [[ $t == 802-3-ethernet || $t == 802-11-wireless ]] || continue
      jq -cn --arg uuid "$b" --arg name "$name" --arg kind "$([[ $t == 802-11-wireless ]] && echo wifi || echo ethernet)" \
        --argjson on "$(nmcli -g connection.secondaries connection show "$b" 2>/dev/null | grep -q "$uuid" && echo true || echo false)" \
        '{uuid:$uuid, name:$name, kind:$kind, on:$on}'
    done < <(nmcli -t -f UUID,TYPE,NAME connection show 2>/dev/null) | jq -cs .)
  # Key password saved? (only whether it exists; the value doesn't leave here)
  local kp=false pp=false sec
  sec=$(nmcli -s -g vpn.secrets connection show "$uuid" 2>/dev/null)
  grep -qE '(^|, )cert-pass = ' <<<"$sec" && kp=true
  grep -qE '(^|, )http-proxy-password = ' <<<"$sec" && pp=true
  sec=""
  jq -cn --argjson data "$data" --argjson certs "$certs" --argjson bases "${bases:-[]}" --argjson kp "$kp" --argjson pp "$pp" \
    '{data:$data, certs:$certs, bases:$bases, certPassSaved:$kp, proxyPassSaved:$pp}'
}

# Validates a vpn.data value according to its type (OVPN_KEYS).
ovpn_valid() {
  local k=$1 v=$2
  [[ $v != *[$'\n\r\t']* && ${#v} -le 1024 ]] || return 1
  case ${OVPN_KEYS[$k]:-} in
  text) return 0 ;;
  # NetworkManager stores any number: out-of-range values would only fail on connect.
  int) [[ $v =~ ^[0-9]{1,7}$ ]] ;;
  u16) [[ $v =~ ^[0-9]{1,5}$ ]] && ((10#$v <= 65535)) ;;
  port) [[ $v =~ ^[0-9]{1,5}$ ]] && ((10#$v >= 1 && 10#$v <= 65535)) ;;
  mssfix) [[ $v == yes ]] || { [[ $v =~ ^[0-9]{1,5}$ ]] && ((10#$v <= 65535)); } ;;
  bool) [[ $v == yes ]] ;;
  word) [[ $v =~ ^[A-Za-z0-9-]{1,32}$ ]] ;;
  tlsver) [[ $v =~ ^1\.[0-3]$ ]] ;;
  peer) [[ $v == server || $v == client ]] ;;
  dir) [[ $v == 0 || $v == 1 ]] ;;
  proxy) [[ $v == http || $v == socks ]] ;;
  compress) [[ $v =~ ^(yes|no|lzo|lz4|lz4-v2|stub|stub-v2|migrate)$ ]] ;;
  complzo) [[ $v =~ ^(yes|no|adaptive|no-by-default)$ ]] ;;
  devtype) [[ $v == tun || $v == tap ]] ;;
  ctype) [[ $v =~ ^(tls|password|password-tls|static-key)$ ]] ;;
  dev) [[ $v =~ ^[A-Za-z0-9_.-]{1,15}$ ]] ;;
  file) [[ $v == /* && -f $v && -r $v ]] && (($(stat -c %s -- "$v") <= 1048576)) ;;
  *) return 1 ;;
  esac
}

# Validates the OpenVPN editor request without changing anything (before the backup).
ovpn_check() {
  local json=$1 k v
  jq -e 'type == "object"' <<<"$json" >/dev/null 2>&1 || fail invalid_argument
  while IFS= read -r -d '' k && IFS= read -r -d '' v; do
    [[ -n ${OVPN_KEYS[$k]:-} ]] || fail not_editable "$k"
    ovpn_valid "$k" "$v" || fail invalid_value "$k"
  done < <(jq -j '.set // {} | to_entries[] | (.key, "\u0000", (.value | tostring), "\u0000")' <<<"$json")
  while IFS= read -r k; do
    [[ -z $k || -n ${OVPN_KEYS[$k]:-} ]] || fail not_editable "$k"
  done < <(jq -r '.remove // [] | .[]' <<<"$json")
}

# Applies the OpenVPN editor changes (OVPN_JSON: {set:{k:v}, remove:[k], secondaries:[uuid]|null}).
# Files chosen outside the certificate folder are copied there (as on import).
apply_ovpn() {
  local uuid=$1 json=$2 k v args=() name dest ext
  name=$(nmcli -g connection.id connection show "$uuid" 2>/dev/null | head -1 | tr -c 'A-Za-z0-9._\n-' '-' | tr -d '\n' | head -c 40)
  [[ -n $name ]] || name=vpn
  while IFS= read -r -d '' k && IFS= read -r -d '' v; do
    [[ -n ${OVPN_KEYS[$k]:-} ]] || fail not_editable "$k"
    ovpn_valid "$k" "$v" || fail invalid_value "$k"
    if [[ ${OVPN_KEYS[$k]} == file && $v != "$CERT_DIR"/* ]]; then
      mkdir -p "$CERT_DIR/nm-openvpn"
      ext=${v##*.}; [[ $ext =~ ^[A-Za-z0-9]{1,5}$ && $ext != "$v" ]] || ext=pem
      dest="$CERT_DIR/nm-openvpn/$name-$k-$(date +%Y%m%d%H%M%S%N).$ext"
      install -m 600 -- "$v" "$dest" || fail save_failed "$k"
      v=$dest
    fi
    args+=(+vpn.data "$k = $(vpn_escape "$v")")
  done < <(jq -j '.set // {} | to_entries[] | (.key, "\u0000", (.value | tostring), "\u0000")' <<<"$json")
  while IFS= read -r k; do
    [[ -n $k ]] || continue
    [[ -n ${OVPN_KEYS[$k]:-} ]] || fail not_editable "$k"
    args+=(-vpn.data "$k")
  done < <(jq -r '.remove // [] | .[]' <<<"$json")
  # Switching to asking for username and password: with nothing saved, ask on every
  # connection (otherwise NetworkManager would try to connect with an empty password).
  if jq -e '.set["connection-type"] // "" | test("password")' <<<"$json" >/dev/null 2>&1 &&
    ! nmcli -g vpn.data connection show "$uuid" 2>/dev/null | grep -q 'password-flags = '; then
    args+=(+vpn.data "password-flags = 2")
  fi
  if ((${#args[@]})); then
    local out
    out=$(nmcli connection modify "$uuid" "${args[@]}" 2>&1) || fail nmcli "$out"
  fi
  # Bring the VPN up by itself with these wired/Wi-Fi connections (their secondaries).
  if jq -e '.secondaries | type == "array"' <<<"$json" >/dev/null 2>&1; then
    local b t want
    while IFS=: read -r b t; do
      [[ $t == 802-3-ethernet || $t == 802-11-wireless ]] || continue
      want=$(jq -r --arg b "$b" '.secondaries | index($b) != null' <<<"$json")
      if nmcli -g connection.secondaries connection show "$b" 2>/dev/null | grep -q "$uuid"; then
        [[ $want == false ]] && nmcli connection modify "$b" -connection.secondaries "$uuid" >/dev/null 2>&1
      else
        [[ $want == true ]] && nmcli connection modify "$b" +connection.secondaries "$uuid" >/dev/null 2>&1
      fi
    done < <(nmcli -t -f UUID,TYPE connection show 2>/dev/null)
  fi
  return 0
}

# Folder where NetworkManager's import copies the VPN certificates.
CERT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/networkmanagement/certificates"

# Files inside CERT_DIR referenced by a VPN connection (ca, cert, key, ta...).
# Read over D-Bus: vpn.data comes as a dictionary, without nmcli's escapes.
vpn_cert_files() {
  [[ $(nmcli -g connection.type connection show "$1" 2>/dev/null) == vpn ]] || return 0
  local path
  path=$(busctl --json=short call org.freedesktop.NetworkManager /org/freedesktop/NetworkManager/Settings \
    org.freedesktop.NetworkManager.Settings GetConnectionByUuid s "$1" 2>/dev/null | jq -r '.data[0] // empty')
  [[ -n $path ]] || return 0
  busctl --json=short call org.freedesktop.NetworkManager "$path" \
    org.freedesktop.NetworkManager.Settings.Connection GetSettings 2>/dev/null |
    jq -r --arg dir "$CERT_DIR/" '.data[0].vpn.data.data // {} | to_entries[] | .value | select(startswith($dir))'
}

# Deletes the given certificates that no other connection uses. Only inside CERT_DIR,
# only regular files (never follows links or leaves the folder).
# Deletes the given certificate copies that no profile and no backup uses any more
# (a backup could restore a profile that points to them). Backups of
# $CERTS_IGNORE_UUID don't count (that profile was deleted).
delete_unused_certs() {
  local f u b
  local -A used=()
  for u in $(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2=="vpn" || $2=="802-11-wireless"{print $1}'); do
    while IFS= read -r f; do [[ -n $f ]] && used[$f]=1; done < <(vpn_cert_files "$u"; wifi_cert_files "$u")
  done
  for b in "$BACKUP_DIR"/*.json; do
    [[ -f $b && -n ${CERTS_IGNORE_UUID:-} && $(basename "$b") == "$CERTS_IGNORE_UUID"-* ]] && continue
    while IFS= read -r f; do [[ -n $f ]] && used[$f]=1; done < <(backup_cert_files "$b")
  done
  for f in "$@"; do
    [[ $f == "$CERT_DIR"/* && $f != *..* && -f $f && ! -L $f ]] || continue
    [[ -n ${used[$f]:-} ]] && continue
    rm -f -- "$f"
  done
}

# Escapes a value for vpn.data / vpn.secrets ("key = value, ...").
vpn_escape() { local v=${1//\\/\\\\}; printf '%s' "${v//,/\\,}"; }

vpn_auth() {
  local uuid=${1:-} line user pass save
  valid_uuid "$uuid"
  [[ $(nmcli -g connection.type connection show "$uuid" 2>/dev/null) == vpn ]] || fail connection_not_found
  IFS= read -r -n 8192 line || true
  save=$(jq -r '.save == true' <<<"$line" 2>/dev/null)
  backup "$uuid" >/dev/null
  if [[ $save == true ]]; then
    user=$(jq -er '.user | strings | select(. != "")' <<<"$line" 2>/dev/null) || fail invalid_argument user
    pass=$(jq -er '.password | strings | select(. != "")' <<<"$line" 2>/dev/null) || fail invalid_argument password
    [[ $user != *$'\n'* && $pass != *$'\n'* ]] || fail invalid_argument
    # Saved by NetworkManager (password-flags=0): lets it connect by itself,
    # but they stay in the profile in /etc/NetworkManager/system-connections (root-only).
    nmcli connection modify "$uuid" +vpn.data "username = $(vpn_escape "$user")" >/dev/null 2>&1 || fail save_failed
    # (Built from stdin: the password never goes on a command line, where "ps" shows it.)
    pass=""
    jq -c '{save:true, value:.password}' <<<"$line" | "$OVPNTOOL" secret "$uuid" password >/dev/null 2>&1 || fail save_failed
  else
    # Always ask: nothing is saved (not even the username); deletes whatever was there.
    nmcli connection modify "$uuid" -vpn.data username >/dev/null 2>&1
    echo '{"save":false}' | "$OVPNTOOL" secret "$uuid" password >/dev/null 2>&1 || fail save_failed
    nmcli connection modify "$uuid" connection.autoconnect no >/dev/null 2>&1 || fail save_failed
  fi
  ok saved
}

# Connects an "always ask" VPN with credentials for this activation only. The password
# goes through a file descriptor; the username only enters NetworkManager's
# memory (--temporary, never on disk) and is removed right after. While the
# connection lasts, they stay in memory in the VPN process.
vpn_up() {
  local uuid=${1:-} line user pass kp pp code out rc start secrets=""
  valid_uuid "$uuid"
  IFS= read -r -n 8192 line || true
  user=$(jq -r '.user // "" | strings' <<<"$line" 2>/dev/null)
  pass=$(jq -r '.password // "" | strings' <<<"$line" 2>/dev/null)
  kp=$(jq -r '.certPass // "" | strings' <<<"$line" 2>/dev/null)
  pp=$(jq -r '.proxyPass // "" | strings' <<<"$line" 2>/dev/null)
  code=$(jq -r '.code // "" | strings' <<<"$line" 2>/dev/null)
  [[ "$user$pass$kp$pp$code" != *$'\n'* ]] || fail invalid_argument
  [[ -n $kp ]] && { key_pass_ok "$uuid" "$kp" || fail bad_keypass; }
  [[ -n $pass ]] && secrets+="vpn.secrets.password:$pass"$'\n'
  [[ -n $kp ]] && secrets+="vpn.secrets.cert-pass:$kp"$'\n'
  [[ -n $pp ]] && secrets+="vpn.secrets.http-proxy-password:$pp"$'\n'
  [[ -n $code ]] && secrets+="vpn.secrets.challenge-response:$code"$'\n'
  [[ -n $user ]] && { nmcli connection modify --temporary "$uuid" +vpn.data "username = $(vpn_escape "$user")" >/dev/null 2>&1 || fail save_failed; }
  start=$(date +%s)
  # --ask: the OpenVPN plugin only asks for the key password in an "interactive" activation;
  # all secrets come from the file and the empty stdin prevents any prompt.
  out=$(nmcli --ask --wait 90 connection up "$uuid" passwd-file <(printf '%s' "$secrets") </dev/null 2>&1); rc=$?
  [[ -n $user ]] && nmcli connection modify --temporary "$uuid" -vpn.data username >/dev/null 2>&1
  ((rc == 0)) && { ok connected; return; }
  stop_if_activating "$uuid"
  vpn_fail "$start" "$out"
}

# Does the password open this VPN's private key? (with a wrong password the OpenVPN
# plugin asks again and the connection hangs until the timeout)
key_pass_ok() {
  local key
  key=$(vpn_data_json "$1" | jq -r '.key // empty')
  [[ -n $key && -r $key ]] || return 0
  grep -q ENCRYPTED -- "$key" 2>/dev/null || return 0
  openssl pkey -in "$key" -noout -passin fd:3 3<<<"$2" >/dev/null 2>&1
}

# nmcli gave up (timeout) but the activation may stay stuck in
# "connecting": bring it down, so it doesn't stay that way forever.
stop_if_activating() {
  [[ $(nmcli -g GENERAL.STATE connection show "$1" 2>/dev/null) == activating ]] &&
    nmcli connection down "$1" >/dev/null 2>&1
  return 0
}

# Private key password (cert-pass) or HTTP proxy password (http-proxy-password):
# saved in the profile or asked on every connection.
vpn_secret() {
  local uuid=${1:-} key=${2:-} line
  valid_uuid "$uuid"
  [[ $key == cert-pass || $key == http-proxy-password ]] || fail not_editable "$key"
  IFS= read -r -n 8192 line || true
  if [[ $key == cert-pass ]] && jq -e '.save == true' <<<"$line" >/dev/null 2>&1; then
    key_pass_ok "$uuid" "$(jq -r '.password // ""' <<<"$line")" || fail bad_keypass
  fi
  backup "$uuid" >/dev/null
  jq -c '{save:(.save == true), value:(.password // "")}' <<<"$line" 2>/dev/null |
    "$OVPNTOOL" secret "$uuid" "$key" 2>/dev/null
}

# First line of "<program> --version", or empty if not installed.
tool_version() {
  command -v "$1" >/dev/null 2>&1 || return 0
  "$@" 2>/dev/null | head -1 | grep -oE '[0-9]+(\.[0-9]+)+[^ ]*' | head -1
}

about() {
  local dir manifest
  dir=$(dirname "$(readlink -f "$0")")
  manifest=$(jq -c '{name, version, author, license, homepage, description}' "$dir/manifest.json" 2>/dev/null || echo '{}')
  jq -cn --argjson m "$manifest" \
    --arg nm "$(tool_version nmcli --version)" \
    --arg bt "$(tool_version bluetoothctl --version)" \
    --arg et "$(tool_version ethtool --version)" \
    --arg om "$(command -v omarchy >/dev/null && omarchy version 2>/dev/null | head -1)" \
    --arg qs "$(tool_version qs --version)" \
    --arg kernel "$(uname -r)" \
    --arg settings "$SETTINGS_FILE" --arg backups "$BACKUP_DIR" --arg plugin "$dir" \
    '{ok:true, manifest:$m,
      tools:{networkmanager:$nm, bluez:$bt, ethtool:$et, omarchy:$om, quickshell:$qs, kernel:$kernel},
      paths:{plugin:$plugin, settings:$settings, backups:$backups}}'
}

cmd=${1:-}; shift || true
case $cmd in
state) state ;;
conn-show) conn_show "${1:-}" ;;
conn-up)
  valid_uuid "${1:-}"; start=$(date +%s)
  wifi_activation_ok "$1" || fail needs_server_check_saved
  out=$(nmcli connection up "$1" 2>&1) && { ok connected; exit 0; }
  stop_if_activating "$1"
  # VPN: the real reason comes from the OpenVPN log (code requested, TLS, certificate...).
  [[ $(nmcli -g connection.type connection show "$1" 2>/dev/null) == vpn ]] && vpn_fail "$start" "$out"
  fail nmcli "$out" ;;
vpn-secret) vpn_secret "${1:-}" "${2:-}" ;;
conn-down) valid_uuid "${1:-}"; out=$(nmcli connection down "$1" 2>&1) && ok disconnected || fail nmcli "$out" ;;
conn-set) conn_set "$@" ;;
conn-delete)
  valid_uuid "${1:-}"
  name=$(nm_get connection.id "$1") || fail connection_not_found
  eth_check_delete "$1"
  # Certificates the import (VPN) or the editor (802.1X) copied (deleted afterwards if nothing else uses them).
  mapfile -t certs < <(vpn_cert_files "$1"; wifi_cert_files "$1"; backup_cert_files "$BACKUP_DIR/$1"-*.json)
  out=$(nmcli connection delete "$1" 2>&1) || fail nmcli "$out"
  # The profile's own backups can no longer be restored: they go with it (and
  # don't keep its certificates).
  rm -f -- "$BACKUP_DIR/$1"-*.json
  ((${#certs[@]})) && CERTS_IGNORE_UUID=$1 delete_unused_certs "${certs[@]}"
  ok forgotten "$name" ;;
eth-add) eth_add "${1:-}" "${2:-}" ;;
hw-info) hw_info "${1:-}" ;;
wifi-rescan) out=$(nmcli device wifi rescan 2>&1) && ok scanning || fail nmcli "$out" ;;
wifi-connect) wifi_connect "${1:-}" ;;
conn-backups) conn_backups "${1:-}" ;;
conn-restore) conn_restore "${1:-}" ;;
backup-delete) backup_delete "${1:-}" ;;
settings-get) settings_get ;;
settings-set) settings_set "${1:-}" "${2:-}" ;;
wifi)
  [[ ${1:-} == on || ${1:-} == off ]] || fail invalid_argument "on|off"
  # Without a Wi-Fi card the radio switch still "turns on": say there is none instead.
  [[ $1 == on ]] && ! nmcli -t -f TYPE device 2>/dev/null | grep -qx wifi && fail no_wifi_card
  [[ $1 == on ]] && wifi_hw_blocked && fail wifi_hw_blocked
  out=$(nmcli radio wifi "$1" 2>&1) && ok "wifi_$1" || fail nmcli "$out" ;;
bt-power)
  [[ ${1:-} == on || ${1:-} == off ]] || fail invalid_argument "on|off"
  [[ $1 == on ]] && rfkill unblock bluetooth 2>/dev/null
  out=$(timeout 5 bluetoothctl power "$1" 2>&1) && ok "bt_$1" || fail nmcli "$out" ;;
bt-scan)
  secs=${1:-10}; [[ $secs =~ ^[0-9]+$ ]] && ((secs >= 1 && secs <= 60)) || fail invalid_argument "seconds"
  timeout $((secs + 5)) bluetoothctl --timeout "$secs" scan on >/dev/null 2>&1
  ok scan_done ;;
bt)
  action=${1:-}; mac=${2:-}
  valid_mac "$mac"
  case $action in
  connect | disconnect | trust | remove) out=$(timeout 20 bluetoothctl "$action" "$mac" 2>&1) ;;
  pair)
    # Pairs, trusts and connects (what a click on "Pair" does in GNOME).
    out=$(timeout 30 bluetoothctl --agent NoInputNoOutput pair "$mac" 2>&1) &&
      timeout 5 bluetoothctl trust "$mac" >/dev/null 2>&1 &&
      out=$(timeout 20 bluetoothctl connect "$mac" 2>&1) ;;
  *) fail unknown_action "$action" ;;
  esac
  rc=$?
  # Event lines ("[CHG] Device … Name: …") carry device names, which could contain
  # these words: only bluetoothctl's own replies count.
  err=$(grep -vE '^\[(CHG|NEW|DEL)\]' <<<"$out" | grep -iE "failed|error|not available" | tail -1)
  if ((rc == 0)) && [[ -z $err ]]; then ok "bt_$action"; exit 0; fi
  # The error is shown as bluetoothctl wrote it (code "nmcli": a system message).
  ((rc == 124)) && [[ -z $err ]] && err="bluetoothctl $action: timed out"
  [[ -n $err ]] || err=$(grep -v '^[[:space:]]*$' <<<"$out" | tail -1)
  fail nmcli "${err:-bluetoothctl $action failed}" ;;
about) about ;;
vpn-types) vpn_types ;;
vpn-install) vpn_install "${1:-}" ;;
vpn-pick) vpn_pick ;;
vpn-import) vpn_import "${1:-}" ;;
vpn-auth) vpn_auth "${1:-}" ;;
vpn-up) vpn_up "${1:-}" ;;
wg-save)
  # 1 JSON line on stdin with peers/port/MTU (the panel never closes stdin).
  IFS= read -r -n 65536 WG_JSON || true
  [[ -n $WG_JSON ]] || fail invalid_argument
  conn_set "$@" ;;
wifi-save)
  IFS= read -r -n 65536 WIFI_JSON || true
  [[ -n $WIFI_JSON ]] || fail invalid_argument
  conn_set "$@" ;;
wifi-cancel) wifi_cancel "${1:-}" ;;
ovpn-save)
  IFS= read -r -n 65536 OVPN_JSON || true
  [[ -n $OVPN_JSON ]] || fail invalid_argument
  conn_set "$@" ;;
pick-file)
  command -v omarchy-file-select >/dev/null || fail missing_tool omarchy-file-select
  f=$("${USER_ENV[@]}" omarchy-file-select --title "${1:-}" 2>/dev/null | head -1); rc=$?
  [[ -n $f ]] || { ((rc == 2)) && fail picker_failed; ok picked ""; exit 0; }
  ok picked "$f" ;;
wg-export) vpn_export "$WGTOOL" "WireGuard .conf" "${1:-}" ;;
ovpn-export) vpn_export "$OVPNTOOL" "OpenVPN .ovpn" "${1:-}" ;;
copy)
  command -v wl-copy >/dev/null || fail missing_tool wl-copy
  # The panel doesn't close stdin: the text comes in a single line, as a JSON string.
  IFS= read -r -n 65536 line || true
  text=$(jq -er 'strings' <<<"$line" 2>/dev/null) || fail invalid_argument "json"
  # Exactly the text, without an extra line break at the end.
  printf '%s' "$text" | wl-copy && ok copied || fail copy_failed ;;
open-url)
  # https links only, passed as an argument (never through a shell).
  [[ ${1:-} =~ ^https://[^[:space:]]+$ ]] || fail invalid_argument "https://"
  setsid -f "${USER_ENV[@]}" xdg-open "$1" >/dev/null 2>&1 </dev/null && ok opened || fail open_failed ;;
*) fail unknown_command "$cmd" ;;
esac

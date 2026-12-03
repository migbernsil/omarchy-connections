# Connections — an Omarchy shell plugin

A keyboard-first panel for [Omarchy](https://omarchy.org) to see and manage network
connections (wired, Wi-Fi, VPN) and Bluetooth devices. It follows the active Omarchy
theme and the language picked under **Setup › Language**.

Everything goes through NetworkManager and BlueZ (`nmcli`, `bluetoothctl`, libnm), so
the panel works alongside any other tool that uses them.

![The Connections panel: overview on the left, the editor of a wired profile on the right](preview.png)

## Why

I made this panel because, as soon as I installed Omarchy, I missed having one place
with a graphical interface where I could quickly change all my network settings.
Omarchy's built-in network tools are deliberately minimal: they're great for joining
a Wi-Fi network, but they don't let you go much further.

If you only use one Wi-Fi network, that's probably all you need. But if you work with
several network cards, move between environments (home, office, a client's site, a lab),
need a fixed IP here and DHCP there, or juggle VPNs, you end up in the terminal with
`nmcli` for every change. Connections puts all of that in one keyboard-friendly panel:
every card, every profile and every VPN, with their full settings, in one place. It also
shows the technical details of each network card (driver, speed, link modes, medium,
offloads…) and lets you change advanced parameters graphically, without memorising
property names.

If Omarchy is to become *the* Linux desktop, I believe every part of the system should be
configurable from a graphical interface, without losing its minimal, keyboard-first
spirit. That serves both DevOps people, who'd rather not spend time in the CLI for
everyday things like networks and VPNs, and people coming from macOS or Windows, who
are used to doing everything through a graphical interface.

## Features

**Overview**
- An "Active" box with the connection in use, its IP, and the default routes (which
  one is carrying the traffic and which ones are backups).
- Collapsible groups: Wired, Wi-Fi, VPN, Bluetooth devices, Network cards.
- IP details (addresses, gateway, DNS, routes) and card details (vendor, model, MAC,
  speed, link modes, medium) for every connection and card.

**Wired**
- Several profiles per card (e.g. DHCP at home, fixed IP at the office).
- A profile can't be deleted while it is active, or if it is the last one left for a card.

**Wi-Fi**
- Scan, connect and forget networks. A wrong password is caught right away instead
  of looping.
- WPA/WPA2 Personal, WPA3 Personal and Enterprise (802.1X: PEAP, TTLS, TLS, PWD).
- Hidden networks.
- Cancel a connection while it is in progress.

**VPN**
- Import WireGuard (`.conf`) and OpenVPN (`.ovpn`) files. The type is detected from the content.
- WireGuard editor: peers, endpoints, allowed IPs, preshared keys, port, MTU, "all
  traffic through the tunnel", and export to a portable `.conf`.
- OpenVPN editor: server, certificates and keys (showing their expiry), security,
  tunnel, proxy and behaviour options. Export to a portable `.ovpn` with the
  certificates included.
- Credentials can be saved or asked on every connection. This covers the private key
  password, the HTTP proxy password and server challenges (second factor).
- A clear reason when a VPN fails (wrong password, rejected certificate, unreachable
  server, TLS…), and a warning in the list when a certificate is about to expire.

**Editor (every connection)**
- IPv4/IPv6 (method, addresses, gateway, DNS, routes), MTU, cloned MAC, autoconnect
  and priority. For wired connections, speed, duplex, Wake-on-LAN and offloads.
- Changes to an active connection are applied live when NetworkManager allows it.
  Otherwise the connection is reconnected.
- A backup is taken before every change and can be restored from the editor. You
  choose how many to keep.

**Bluetooth**
- Power, scan, pair, trust, connect, disconnect and remove devices.

**Keyboard**
- `↑ ↓` / `Tab` move, `Enter` / `Space` select, `← →` fold or unfold groups, `Esc`
  goes back or closes, `Ctrl+S` saves in the editor, `R` refreshes.
- The mouse works too. The focus highlight only shows while you use the keyboard.

## Requirements

Installed by default on Omarchy:
- NetworkManager (`nmcli`), BlueZ (`bluetoothctl`), `jq`, `openssl`, `iw`
- Python 3 with PyGObject and the NetworkManager introspection data (libnm), used by
  the helpers for WireGuard, OpenVPN and Wi-Fi secrets
- `omarchy-file-select`, `wl-copy`

Optional:
- `ethtool`: card details, link modes, speed and duplex
- `networkmanager-openvpn`: OpenVPN support. The panel offers to install it when you
  add an OpenVPN connection.

## Install

```sh
omarchy plugin add https://github.com/migbernsil/omarchy-connections.git --enable
```

Then add the keybinding, the menu entry and the window rule:

```sh
~/.config/omarchy/plugins/miguel.connections/setup.sh install
```

This adds three lines to your own config files, after backing each one up
(`<file>.bak.<epoch>`):

| What | Where |
|---|---|
| `SUPER + CTRL + ALT + N` opens the panel | `~/.config/hypr/bindings.lua` |
| **Connections** under **Setup › Network** in the Omarchy menu | `~/.config/omarchy/extensions/omarchy-menu.jsonc` |
| The panel window floats, centred, at 680×820 (smaller on small screens) | `~/.config/hypr/hyprland.lua` |

- **Another key:** `setup.sh install --key "SUPER + SHIFT + N"`. If the key is already in
  use, the script skips the binding and tells you.
- **Undo:** `setup.sh remove` removes only the lines the script added. Run it before
  `omarchy plugin remove miguel.connections`.
- **Check:** `setup.sh status` shows what is set.
- **After updating or reinstalling:** if the panel still looks like the old version,
  run `omarchy restart shell` (the running shell may keep the previous one loaded).

You can also open the panel without any of this:

```sh
omarchy-shell shell toggle miguel.connections
```

<details>
<summary>Adding the lines by hand</summary>

`~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + CTRL + ALT + N", "Connections", { panel = "miguel.connections" })
```

`~/.config/hypr/hyprland.lua`:

```lua
o.window({ class = "^org.quickshell$", title = "^Connections$" }, { float = true, center = true, size = "min(680,monitor_w*0.9) min(820,monitor_h*0.85)" })
```

`~/.config/omarchy/extensions/omarchy-menu.jsonc`, inside the outer braces:

```jsonc
"setup.network.connections": {"icon":"󰛳","label":"Connections","aliases":["connections"],"action":"omarchy-shell shell summon miguel.connections"},
```

</details>

## Privacy and security

- The panel never runs commands through a shell. Network and device names are shown
  as plain text.
- Passwords and keys never go on a command line. They are passed through stdin, a
  file descriptor or libnm.
- Secrets you choose to save are stored by NetworkManager in
  `/etc/NetworkManager/system-connections`, which only root can read. Secrets set to
  "always ask" are kept in memory only, for that connection.
- Enterprise Wi-Fi with a password (PEAP, TTLS): the password is only sent to a server
  whose certificate is for the domain you enter and is signed by an authority the system
  trusts or by the network's own CA certificate. Without that check, a fake access point
  could get the password, so the panel doesn't allow it. This also applies to saved
  profiles (including ones made by older versions or other tools): the panel won't
  activate one that doesn't check the server, and opens its editor instead.
- The private keys and preshared keys of WireGuard and OpenVPN never reach the panel.
- Backups never include secrets.
- No telemetry and no logs of your activity.

## Where things are kept

| What | Where |
|---|---|
| Settings (number of backups) | `~/.config/miguel-connections/settings.json` |
| Backups of connection settings | `~/.local/state/miguel-connections/backups/` |
| Imported VPN certificates | `~/.local/share/networkmanagement/certificates/nm-openvpn/` |
| 802.1X certificates | `~/.local/share/networkmanagement/certificates/802-1x/` |

## Translations

The plugin ships catalogs for every language Omarchy supports, in `i18n/<code>.json`.
English (`en.json`) is the reference, and a missing string falls back to English.
Right-to-left languages (Arabic, Hebrew, Persian, Urdu) get a mirrored layout, as in
Omarchy's own panels.

Most translations were machine-assisted and still need a native speaker's review.
[`translations/`](translations/README.md) has one page per language with the choices
to check, and a script to validate a catalog. Corrections are welcome.

## Known limitations

- VPN types other than WireGuard and OpenVPN (OpenConnect, Fortinet, L2TP, IKEv2…)
  aren't supported yet.
- WEP Wi-Fi networks aren't supported, because WEP is insecure.

## Licence

MIT © Miguel B. Silva

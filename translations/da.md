# Danish (Dansk) — `da`

Catalog: [`i18n/da.json`](../i18n/da.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Datachifre” / “Reservechiffer”.

| Key | English | Current |
|---|---|---|
| `field.ovpn:data-ciphers` | Data ciphers | Datachifre |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | Reservechiffer |

### 2. “Par” for Pair, copied from Omarchy's Danish; “Parr” would be the usual imperative.

| Key | English | Current |
|---|---|---|
| `pair` | Pair | Par |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hardware` | Hardware |
| `field.connection.interface-name` | Interface |
| `field.gateway` | Gateway |
| `hw.product` | Model |
| `hw.interface` | Interface |
| `hw.driver` | Driver |
| `hw.firmware` | Firmware |
| `hw.link` | Link |
| `hw.autoneg` | Auto-negotiation |
| `hw.port` | Port |
| `hw.offloads` | Offloads |
| `hw.signal` | Signal |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.interface` | Interface |
| `field.mac.permanent` | Permanent MAC |
| `medium.fiber` | Fiber |
| `about.version` | Version %1 |
| `about.system` | System |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:tls-version-min` | Minimum TLS |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.0` | 0 (server) |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.server` | Server |
| `opt.wifi:security.wpa-psk` | WPA/WPA2 Personal |
| `opt.wifi:security.sae` | WPA3 Personal |
| `opt.wifi:security.wpa-eap` | Enterprise (802.1X) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `field.feature-tx` | Send checksums | Kontrolsummer ved afsendelse |
| `field.tx` | Send checksums | Kontrolsummer ved afsendelse |

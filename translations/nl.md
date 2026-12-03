# Dutch (Nederlands) — `nl`

Catalog: [`i18n/nl.json`](../i18n/nl.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Uses “je”, like Omarchy's Dutch.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Datacijfers” / “Terugvalcijfer” for the OpenVPN cipher terms.

| Key | English | Current |
|---|---|---|
| `field.ovpn:data-ciphers` | Data ciphers | Datacijfers |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | Terugvalcijfer |

### 2. “Aangeboden modi” for advertised link modes.

| Key | English | Current |
|---|---|---|
| `hw.advertised` | Advertised modes | Aangeboden modi |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hardware` | Hardware |
| `field.connection.interface-name` | Interface |
| `field.gateway` | Gateway |
| `field.routes` | Routes |
| `openNetwork` | Open |
| `details` | Details |
| `halfDuplex` | half-duplex |
| `hw.product` | Model |
| `hw.interface` | Interface |
| `hw.firmware` | Firmware |
| `hw.link` | Link |
| `hw.autoneg` | Auto-negotiation |
| `hw.offloads` | Offloads |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `field.band` | Band |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.interface` | Interface |
| `field.mac.permanent` | Permanent MAC |
| `routes` | Routes |
| `field.medium` | Medium |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `wg.allowedIps` | Routes via tunnel (AllowedIPs) |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `field.ovpn:remote` | Servers |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.0` | 0 (server) |
| `opt.ovpn:ta-dir.1` | 1 (client) |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.server` | Server |
| `opt.ovpn:ns-cert-type.client` | Client |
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
| `field.feature-tx` | Send checksums | Controlesommen bij verzenden |
| `field.tx` | Send checksums | Controlesommen bij verzenden |

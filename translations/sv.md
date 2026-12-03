# Swedish (Svenska) — `sv`

Catalog: [`i18n/sv.json`](../i18n/sv.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- A space goes before the percent sign (“%1 % batteri”).
- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Fördelad nyckel” for preshared key.

| Key | English | Current |
|---|---|---|
| `wg.psk` | Preshared key | Fördelad nyckel |

### 2. “%1 alternativ” has no “(s)” form, because the Swedish plural is the same as the singular.

| Key | English | Current |
|---|---|---|
| `ovpn.otherCount` | %1 option(s) | %1 alternativ |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.gateway` | Gateway |
| `hw.firmware` | Firmware |
| `hw.port` | Port |
| `hw.offloads` | Offloads |
| `hw.signal` | Signal |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `field.band` | Band |
| `opt.duplex.full` | Full duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `field.mac.permanent` | Permanent MAC |
| `field.medium` | Medium |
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
| `field.feature-tx` | Send checksums | Kontrollsummor vid sändning |
| `field.tx` | Send checksums | Kontrollsummor vid sändning |

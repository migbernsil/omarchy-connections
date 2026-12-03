# Thai (ไทย) — `th`

Catalog: [`i18n/th.json`](../i18n/th.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plain "" quotes.
- Plural categories used (from Omarchy's `plural.jq`): `other`.

## Choices to check

### 1. Several technical terms stay in English, as Thai interfaces usually leave them: Offload, Checksum, Duplex, Magic packet, Netmask, metric, Endpoint, handshake.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |
| `field.rx` | Receive checksums | Checksum ขารับ |
| `field.duplex` | Duplex | Duplex |
| `opt.duplex.half` | Half duplex | Half duplex |
| `opt.duplex.full` | Full duplex | Full duplex |
| `opt.wake-on-lan.magic` | Magic packet | Magic packet |
| `ip.mask` | Netmask | Netmask |
| `metric` | metric %1 | metric %1 |
| `wg.endpoint` | Endpoint (address:port) | Endpoint (ที่อยู่:พอร์ต) |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `halfDuplex` | half-duplex |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.mask` | Netmask |
| `metric` | metric %1 |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

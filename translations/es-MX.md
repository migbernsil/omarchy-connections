# Spanish (Mexico) (Español (México)) — `es-MX`

Catalog: [`i18n/es-MX.json`](../i18n/es-MX.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `many`, `other`.

## Choices to check

### 1. “Respaldo(s)” for backup (Mexican usage, rather than “copia de seguridad”).

| Key | English | Current |
|---|---|---|
| `backups` | Backups | Respaldos |
| `keepBackups` | Backups to keep | Respaldos a conservar |

### 2. The offload fields are translated (“Descarga de segmentación…”) but the section heading stays “Offloads”.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offloads |
| `field.tso` | TCP segmentation offload (TSO) | Descarga de segmentación TCP (TSO) |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `general` | General |
| `hardware` | Hardware |
| `method.manual` | Manual |
| `halfDuplex` | half-duplex |
| `hw.firmware` | Firmware |
| `hw.offloads` | Offloads |
| `field.wake-on-lan` | Wake-on-LAN |
| `medium.cable` | Cable |
| `about.pluginDir` | Plugin |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:security.wpa-psk` | WPA/WPA2 Personal |
| `opt.wifi:security.sae` | WPA3 Personal |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

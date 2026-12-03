# Polish (Polski) — `pl`

Catalog: [`i18n/pl.json`](../i18n/pl.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `many`, `other`.

## Choices to check

### 1. “Odciążanie” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Odciążanie |
| `field.tso` | TCP segmentation offload (TSO) | Odciążanie segmentacji TCP (TSO) |

### 2. “Medium” for the transmission medium label.

| Key | English | Current |
|---|---|---|
| `field.medium` | Medium | Medium |

### 3. The security type names are left in English.

| Key | English | Current |
|---|---|---|
| `opt.wifi:security.wpa-psk` | WPA/WPA2 Personal | WPA/WPA2 Personal |
| `opt.wifi:security.sae` | WPA3 Personal | WPA3 Personal |
| `opt.wifi:security.wpa-eap` | Enterprise (802.1X) | Enterprise (802.1X) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) | Enhanced Open (OWE) |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.product` | Model |
| `hw.port` | Port |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.medium` | Medium |
| `about.system` | System |
| `wg.port` | port |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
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
| `msg.invalid_backup` | Invalid backup | Nieprawidłowa kopia zapasowa |

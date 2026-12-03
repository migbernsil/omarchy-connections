# Serbian (Српски) — `sr`

Catalog: [`i18n/sr.json`](../i18n/sr.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Cyrillic script, like Omarchy's Serbian.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `other`.

## Choices to check

### 1. Omarchy's Serbian writes Bluetooth as “Блутут” in its title but “Bluetooth” elsewhere; this catalog keeps “Bluetooth”.

| Key | English | Current |
|---|---|---|
| `btDevices` | Bluetooth devices | Bluetooth уређаји |
| `btOff` | Bluetooth is off | Bluetooth је искључен |

### 2. “Offload функције” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload функције |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |

### 3. “акредитиви” for credentials.

| Key | English | Current |
|---|---|---|
| `field.ovpn:creds` | Credentials | Акредитиви |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:mssfix` | MSS fix |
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
| `field.feature-tx` | Send checksums | Контролни збирови при слању |
| `field.tx` | Send checksums | Контролни збирови при слању |

# Icelandic (Íslenska) — `is`

Catalog: [`i18n/is.json`](../i18n/is.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Afhleðsla” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Afhleðsla |
| `field.tso` | TCP segmentation offload (TSO) | TCP-bútunarafhleðsla (TSO) |

### 2. “Netskil” for interface.

| Key | English | Current |
|---|---|---|
| `hw.interface` | Interface | Netskil |

### 3. “Hálftvíátta/tvíátta” for duplex.

| Key | English | Current |
|---|---|---|
| `field.duplex` | Duplex | Tvíátta |
| `opt.duplex.half` | Half duplex | Hálftvíátta |
| `opt.duplex.full` | Full duplex | Full tvíátta |

### 4. “Tengill” for link.

| Key | English | Current |
|---|---|---|
| `hw.link` | Link | Tengill |

### 5. “%1 valkostur/valkostir”.

| Key | English | Current |
|---|---|---|
| `ovpn.otherCount` | %1 option(s) | %1 valkostur/valkostir |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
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

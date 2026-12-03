# Russian (Русский) — `ru`

Catalog: [`i18n/ru.json`](../i18n/ru.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `many`, `other`.

## Choices to check

### 1. «Разгрузка» for offloads (TSO/GSO/GRO).

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Разгрузка |
| `field.tso` | TCP segmentation offload (TSO) | Разгрузка сегментации TCP (TSO) |

### 2. “Endpoint” kept in English.

| Key | English | Current |
|---|---|---|
| `wg.endpoint` | Endpoint (address:port) | Endpoint (адрес:порт) |

### 3. Rewritten without a plural form: «Профилей: %1» and «через %1 дн.».

| Key | English | Current |
|---|---|---|
| `ethAdd.profiles` | %1 profile(s) | Профилей: %1 |
| `vpn.certExpiresIn` | certificate expires in %1 days | сертификат истекает через %1 дн. |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `field.ovpn:auth` | HMAC (auth) |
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
| `restored` | Backup restored | Резервная копия восстановлена |
| `msg.restored` | Backup restored | Резервная копия восстановлена |
| `wg.psk` | Preshared key | Общий ключ (PresharedKey) |

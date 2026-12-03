# Hindi (हिन्दी) — `hi`

Catalog: [`i18n/hi.json`](../i18n/hi.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. जोड़ें for Pair is Omarchy's word, but can also read as “add”.

| Key | English | Current |
|---|---|---|
| `pair` | Pair | जोड़ें |

### 2. खोज डोमेन for search domains.

| Key | English | Current |
|---|---|---|
| `field.dns-search` | Search domains | खोज डोमेन |

### 3. सिफ़र / फ़ॉलबैक सिफ़र are loanwords.

| Key | English | Current |
|---|---|---|
| `field.ovpn:data-ciphers` | Data ciphers | डेटा सिफ़र |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | फ़ॉलबैक सिफ़र |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.wake-on-lan` | Wake-on-LAN |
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

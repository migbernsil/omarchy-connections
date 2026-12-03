# Chinese (Traditional) (繁體中文) — `zh-TW`

Catalog: [`i18n/zh-TW.json`](../i18n/zh-TW.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Quotes use 「」.
- Plural categories used (from Omarchy's `plural.jq`): `other`.

## Choices to check

### 1. 藍牙 is used for Bluetooth, as in Omarchy's zh-TW catalog.

| Key | English | Current |
|---|---|---|
| `btDevices` | Bluetooth devices | 藍牙裝置 |
| `btOff` | Bluetooth is off | 藍牙已關閉 |

### 2. Proxy stays in English.

| Key | English | Current |
|---|---|---|
| `ovpnproxy` | Proxy | Proxy |
| `field.ovpn:proxy-server` | Proxy server | Proxy 伺服器 |

### 3. 計量 for metric.

| Key | English | Current |
|---|---|---|
| `metric` | metric %1 | 計量 %1 |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.wake-on-lan` | Wake-on-LAN |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

# Japanese (日本語) — `ja`

Catalog: [`i18n/ja.json`](../i18n/ja.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Quotes use 「」.
- Plural categories used (from Omarchy's `plural.jq`): `other`.

## Choices to check

### 1. “Forget” is 登録解除 for Bluetooth (Omarchy's term) but 削除 for Wi-Fi, matching Omarchy's 「ネットワークを削除」.

| Key | English | Current |
|---|---|---|
| `forget` | Forget | 登録解除 |
| `confirmForget` | Forget %1? You will need to pair it again. | %1 の登録を解除しますか？もう一度ペアリングが必要になります。 |

### 2. “Hidden network” is 非公開ネットワーク.

| Key | English | Current |
|---|---|---|
| `wifi.addHidden` | Hidden network | 非公開ネットワーク |
| `wifi.hiddenTitle` | Connect to a hidden network | 非公開ネットワークに接続 |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.wake-on-lan` | Wake-on-LAN |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

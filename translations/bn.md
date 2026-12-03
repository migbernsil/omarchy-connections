# Bengali (বাংলা) — `bn`

Catalog: [`i18n/bn.json`](../i18n/bn.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. লিংক-লোকাল (Link-local) written in Bengali script.

| Key | English | Current |
|---|---|---|
| `method.link-local` | Link-local only | শুধু লিংক-লোকাল |

### 2. তারযুক্ত for Wired.

| Key | English | Current |
|---|---|---|
| `wired` | Wired | তারযুক্ত |

### 3. Numbers inside the text (8, 44…) use ASCII digits, while Omarchy's Bengali formats numbers with Bengali digits (০–৯).

| Key | English | Current |
|---|---|---|
| `msg.wifi_password_length` | The password must have 8 to 63 characters | পাসওয়ার্ড 8 থেকে 63 অক্ষরের হতে হবে |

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

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `restored` | Backup restored | ব্যাকআপ পুনরুদ্ধার করা হয়েছে |
| `msg.restored` | Backup restored | ব্যাকআপ পুনরুদ্ধার করা হয়েছে |

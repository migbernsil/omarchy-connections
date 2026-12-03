# Lithuanian (Lietuvių) — `lt`

Catalog: [`i18n/lt.json`](../i18n/lt.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `other`.

## Choices to check

### 1. “Ryšiai” for the title Connections (“ryšys” is used for connection throughout).

| Key | English | Current |
|---|---|---|
| `title` | Connections | Ryšiai |

### 2. “Prisijungti”/“Atsijungti” follow Omarchy's network wording; its Bluetooth panel uses “Prijungti”/“Atjungti”.

| Key | English | Current |
|---|---|---|
| `connect` | Connect | Prisijungti |

### 3. “iškrovimai” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Iškrovimai |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentavimo iškrovimas (TSO) |

### 4. “Programinė aparatinė įranga” for Firmware is long.

| Key | English | Current |
|---|---|---|
| `hw.firmware` | Firmware | Programinė aparatinė įranga |

### 5. The security type names are left in English.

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
| `field.wake-on-lan` | Wake-on-LAN |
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
| `msg.bt_trust` | Device trusted | Įrenginys pažymėtas patikimu |
| `hw.firmware` | Firmware | Programinė aparatinė įranga |
| `deleteBackup` | Delete backup | Ištrinti atsarginę kopiją |
| `vpnAuth.saveCreds` | Save credentials | Išsaugoti prisijungimo duomenis |
| `wg.psk` | Preshared key | Iš anksto bendrinamas raktas |
| `field.ovpn:proxy-port` | Proxy port | Tarpinio serverio prievadas |
| `field.ovpn:http-proxy-username` | Proxy username | Tarpinio serverio naudotojas |
| `field.ovpn:proxypass` | Proxy password | Tarpinio serverio slaptažodis |
| `vpnAuth.proxyPass` | Proxy password | Tarpinio serverio slaptažodis |

# Uzbek (Oʻzbekcha) — `uz`

Catalog: [`i18n/uz.json`](../i18n/uz.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Latin script, like Omarchy's Uzbek. oʻ/gʻ use ʻ (U+02BB) and the apostrophe uses ʼ (U+02BC).
- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. «Yuklamani oʻtkazish» for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Yuklamani oʻtkazish |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentatsiyasini oʻtkazish (TSO) |

### 2. «Proshivka» for firmware.

| Key | English | Current |
|---|---|---|
| `hw.firmware` | Firmware | Proshivka |

### 3. «soxtalashtirilgan» for a spoofed MAC.

| Key | English | Current |
|---|---|---|
| `macSpoofed` | spoofed | soxtalashtirilgan |

### 4. “Endpoint” and “Personal”/“Enterprise” kept in English.

| Key | English | Current |
|---|---|---|
| `wg.endpoint` | Endpoint (address:port) | Endpoint (manzil:port) |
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
| `hw.signal` | Signal |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `medium.virtual` | Virtual (tunnel) |
| `wg.peer` | Server |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:tunnel-mtu` | Tunnel MTU |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.0` | 0 (server) |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.server` | Server |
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
| `msg.missing_pairs` | Nothing to save | Saqlash uchun hech narsa yoʻq |
| `msg.bt_trust` | Device trusted | Qurilma ishonchli deb belgilandi |
| `hw.supported` | Supported modes | Qoʻllab-quvvatlanadigan rejimlar |
| `wg.psk` | Preshared key | Oldindan ulashilgan kalit |

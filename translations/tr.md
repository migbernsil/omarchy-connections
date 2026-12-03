# Turkish (Türkçe) — `tr`

Catalog: [`i18n/tr.json`](../i18n/tr.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. «yük boşaltma» for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Yük boşaltmalar |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentasyon boşaltma (TSO) |

### 2. Turkish puts the percent sign first; written as “%%1” so it shows e.g. “%85”.

| Key | English | Current |
|---|---|---|
| `battery` | %1% battery | Pil %%1 |

### 3. Security names translated: “Kişisel”, “Kurumsal”, “Gelişmiş Açık”.

| Key | English | Current |
|---|---|---|
| `opt.wifi:security.wpa-psk` | WPA/WPA2 Personal | WPA/WPA2 Kişisel |
| `opt.wifi:security.sae` | WPA3 Personal | WPA3 Kişisel |
| `opt.wifi:security.wpa-eap` | Enterprise (802.1X) | Kurumsal (802.1X) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) | Gelişmiş Açık (OWE) |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.product` | Model |
| `hw.port` | Port |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `medium.fiber` | Fiber |
| `wg.port` | port |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `field.feature-tx` | Send checksums | Gönderme sağlama toplamları |
| `field.tx` | Send checksums | Gönderme sağlama toplamları |

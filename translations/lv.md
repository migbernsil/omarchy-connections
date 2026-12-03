# Latvian (Latviešu) — `lv`

Catalog: [`i18n/lv.json`](../i18n/lv.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `zero`, `one`, `other`.

## Choices to check

### 1. “Slodzes nodošana” for offload.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Slodzes nodošana |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentēšanas nodošana (TSO) |

### 2. Count strings rewritten as “Saglabāti: %1”, “Profili: %1”, “Opcijas: %1” to avoid singular/plural problems.

| Key | English | Current |
|---|---|---|
| `ethAdd.profiles` | %1 profile(s) | Profili: %1 |
| `ovpn.otherCount` | %1 option(s) | Opcijas: %1 |

### 3. Shortened to “pēc %1 d.” for the same reason.

| Key | English | Current |
|---|---|---|
| `vpn.certExpiresIn` | certificate expires in %1 days | sertifikāta derīgums beigsies pēc %1 d. |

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

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `msg.bt_trust` | Device trusted | Ierīce atzīmēta kā uzticama |
| `wg.psk` | Preshared key | Iepriekš koplietota atslēga |
| `field.ovpn:http-proxy-username` | Proxy username | Starpniekservera lietotājvārds |

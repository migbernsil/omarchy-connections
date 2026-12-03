# Greek (Ελληνικά) — `el`

Catalog: [`i18n/el.json`](../i18n/el.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Informal “εσύ”, like Omarchy's Greek.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. «Εκφορτώσεις» for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Εκφορτώσεις |
| `field.tso` | TCP segmentation offload (TSO) | Εκφόρτωση τμηματοποίησης TCP (TSO) |

### 2. “Forget” is «Αφαίρεση», as in Omarchy's Greek.

| Key | English | Current |
|---|---|---|
| `forget` | Forget | Αφαίρεση |
| `confirmForget` | Forget %1? You will need to pair it again. | Αφαίρεση του %1; Θα χρειαστεί να το ζευγαρώσεις ξανά. |

### 3. “Checksum”, full/half duplex and “proxy” kept in Latin letters.

| Key | English | Current |
|---|---|---|
| `field.rx` | Receive checksums | Checksum λήψης |
| `field.duplex` | Duplex | Duplex |
| `opt.duplex.half` | Half duplex | Half duplex |
| `opt.duplex.full` | Full duplex | Full duplex |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `halfDuplex` | half-duplex |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `ovpnproxy` | Proxy |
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
| `wifiOff` | Wi-Fi is off | Το Wi-Fi είναι απενεργοποιημένο |
| `btOff` | Bluetooth is off | Το Bluetooth είναι απενεργοποιημένο |
| `restored` | Backup restored | Το αντίγραφο ασφαλείας επαναφέρθηκε |
| `msg.invalid_backup` | Invalid backup | Μη έγκυρο αντίγραφο ασφαλείας |
| `msg.restored` | Backup restored | Το αντίγραφο ασφαλείας επαναφέρθηκε |

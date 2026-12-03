# Hungarian (Magyar) — `hu`

Catalog: [`i18n/hu.json`](../i18n/hu.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Informal “te”, like Omarchy's Hungarian.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Offloadok” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offloadok |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |

### 2. “Leválasztás” for Disconnect; Omarchy's Hungarian uses both “Levállítás” and “Leválasztás”.

| Key | English | Current |
|---|---|---|
| `connect` | Connect | Csatlakozás |

### 3. “Speciális” for Advanced.

| Key | English | Current |
|---|---|---|
| `advanced` | Advanced | Speciális |

### 4. The one and other plural forms are identical, because Hungarian uses the singular after a number.

| Key | English | Current |
|---|---|---|
| `showMoreConns` | one: Show %1 more connection · other: Show %1 more connections | one: Még %1 kapcsolat megjelenítése · other: Még %1 kapcsolat megjelenítése |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.firmware` | Firmware |
| `hw.link` | Link |
| `hw.port` | Port |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `opt.wake-on-lan.magic` | Magic packet |
| `wg.port` | port |
| `ovpnproxy` | Proxy |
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
| `restored` | Backup restored | Biztonsági mentés visszaállítva |
| `field.ignore-auto-dns` | Ignore automatic DNS | Automatikus DNS figyelmen kívül hagyása |
| `msg.invalid_backup` | Invalid backup | Érvénytelen biztonsági mentés |
| `msg.restored` | Backup restored | Biztonsági mentés visszaállítva |
| `msg.bt_trust` | Device trusted | Eszköz megbízhatónak jelölve |
| `field.feature-tx` | Send checksums | Ellenőrzőösszegek küldéskor |
| `field.tx` | Send checksums | Ellenőrzőösszegek küldéskor |

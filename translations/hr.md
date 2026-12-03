# Croatian (Hrvatski) — `hr`

Catalog: [`i18n/hr.json`](../i18n/hr.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Uses the formal “Vi”, like Omarchy's Croatian.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `other`.

## Choices to check

### 1. “offloadovi” (loanword) for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offloadovi |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |

### 2. “Firmver” for firmware.

| Key | English | Current |
|---|---|---|
| `hw.firmware` | Firmware | Firmver |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.product` | Model |
| `hw.signal` | Signal |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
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
| `field.feature-tx` | Send checksums | Kontrolni zbrojevi pri slanju |
| `field.tx` | Send checksums | Kontrolni zbrojevi pri slanju |
| `msg.backup_deleted` | Backup deleted | Sigurnosna kopija izbrisana |
| `wg.psk` | Preshared key | Unaprijed dijeljeni ključ |

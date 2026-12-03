# Slovenian (Slovenščina) — `sl`

Catalog: [`i18n/sl.json`](../i18n/sl.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Uses the informal “ti”, like Omarchy's Slovenian.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `two`, `few`, `other`.

## Choices to check

### 1. “Razbremenitve” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Razbremenitve |
| `field.tso` | TCP segmentation offload (TSO) | Razbremenitev segmentacije TCP (TSO) |

### 2. “Strojna programska oprema” for Firmware is long.

| Key | English | Current |
|---|---|---|
| `hw.firmware` | Firmware | Strojna programska oprema |

### 3. “Posredniški strežnik” / “posrednik” for proxy.

| Key | English | Current |
|---|---|---|
| `ovpnproxy` | Proxy | Posredniški strežnik |
| `field.ovpn:proxy-server` | Proxy server | Posredniški strežnik |

### 4. The security type names are left in English.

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
| `hw.product` | Model |
| `hw.signal` | Signal |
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
| `msg.invalid_backup` | Invalid backup | Neveljavna varnostna kopija |
| `msg.bt_trust` | Device trusted | Naprava označena kot zaupanja vredna |
| `hw.firmware` | Firmware | Strojna programska oprema |
| `backupsOff` | None (backups off) | Brez (varnostne kopije izklopljene) |

# Estonian (Eesti) — `et`

Catalog: [`i18n/et.json`](../i18n/et.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Koormuse ülevõtt” for offload.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Koormuse ülevõtt |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentimise ülevõtt (TSO) |

### 2. “Seo” for Pair, taken from Omarchy.

| Key | English | Current |
|---|---|---|
| `pair` | Pair | Seo |

### 3. “%1 profiil(i)” / “%1 valik(ut)”.

| Key | English | Current |
|---|---|---|
| `ethAdd.profiles` | %1 profile(s) | %1 profiil(i) |
| `ovpn.otherCount` | %1 option(s) | %1 valik(ut) |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.link` | Link |
| `hw.port` | Port |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `field.ovpn:auth` | HMAC (auth) |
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
| `msg.bt_trust` | Device trusted | Seade märgiti usaldusväärseks |
| `outOfRange` | out of range | lubatud vahemikust väljas |

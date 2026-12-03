# Slovak (Slovenčina) — `sk`

Catalog: [`i18n/sk.json`](../i18n/sk.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `other`.

## Choices to check

### 1. “Offloady” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offloady |
| `field.tso` | TCP segmentation offload (TSO) | Offload segmentácie TCP (TSO) |

### 2. “Magic packet” left in English.

| Key | English | Current |
|---|---|---|
| `opt.wake-on-lan.magic` | Magic packet | Magic packet |

### 3. The security type names are left in English.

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
| `hw.port` | Port |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:proxy-server` | Proxy server |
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
| `msg.bt_trust` | Device trusted | Zariadenie označené ako dôveryhodné |
| `field.feature-tx` | Send checksums | Kontrolné súčty odosielania |
| `field.tx` | Send checksums | Kontrolné súčty odosielania |

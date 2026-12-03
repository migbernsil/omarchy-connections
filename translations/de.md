# German (Deutsch) — `de`

Catalog: [`i18n/de.json`](../i18n/de.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Uses “du”, like Omarchy's German.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “geändert” for a spoofed MAC.

| Key | English | Current |
|---|---|---|
| `macSpoofed` | spoofed | geändert |

### 2. “Reserve” for a backup route.

| Key | English | Current |
|---|---|---|
| `backupRoute` | backup | Reserve |

### 3. “Angebotene Modi” for advertised link modes.

| Key | English | Current |
|---|---|---|
| `hw.advertised` | Advertised modes | Angebotene Modi |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hardware` | Hardware |
| `field.connection.id` | Name |
| `field.gateway` | Gateway |
| `details` | Details |
| `hw.firmware` | Firmware |
| `hw.link` | Link |
| `hw.port` | Port |
| `hw.offloads` | Offloads |
| `hw.signal` | Signal |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.band` | Band |
| `field.medium` | Medium |
| `about.version` | Version %1 |
| `about.system` | System |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.server` | Server |
| `opt.ovpn:ns-cert-type.client` | Client |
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
| `wg.serverKey` | Server public key | Öffentlicher Schlüssel des Servers |

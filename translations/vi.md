# Vietnamese (Tiếng Việt) — `vi`

Catalog: [`i18n/vi.json`](../i18n/vi.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `other`.

## Choices to check

### 1. “Offload”, “Checksum”, “tunnel”, “Endpoint” and “Magic packet” left in English.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload |
| `field.tso` | TCP segmentation offload (TSO) | Offload phân đoạn TCP (TSO) |
| `field.rx` | Receive checksums | Checksum nhận |
| `ovpntun` | Tunnel | Tunnel |
| `wg.endpoint` | Endpoint (address:port) | Endpoint (địa chỉ:cổng) |
| `opt.wake-on-lan.magic` | Magic packet | Magic packet |

### 2. “Card mạng” for network card.

| Key | English | Current |
|---|---|---|
| `hw.interface` | Interface | Giao diện |

### 3. “Môi trường” for the transmission medium.

| Key | English | Current |
|---|---|---|
| `field.medium` | Medium | Môi trường |

### 4. “giả mạo” for a spoofed MAC.

| Key | English | Current |
|---|---|---|
| `macSpoofed` | spoofed | giả mạo |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.firmware` | Firmware |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `metric` | metric %1 |
| `about.pluginDir` | Plugin |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

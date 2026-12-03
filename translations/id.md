# Indonesian (Bahasa Indonesia) — `id`

Catalog: [`i18n/id.json`](../i18n/id.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `other`.

## Choices to check

### 1. “Terowongan” for tunnel.

| Key | English | Current |
|---|---|---|
| `ovpntun` | Tunnel | Terowongan |

### 2. “Kunci pra-bagi” for preshared key.

| Key | English | Current |
|---|---|---|
| `wg.psk` | Preshared key | Kunci pra-bagi |

### 3. “Cipher”, “Offload” and Half/Full duplex left in English.

| Key | English | Current |
|---|---|---|
| `field.ovpn:data-ciphers` | Data ciphers | Cipher data |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | Cipher cadangan |
| `hw.offloads` | Offloads | Offload |
| `field.tso` | TCP segmentation offload (TSO) | Offload segmentasi TCP (TSO) |
| `field.duplex` | Duplex | Dupleks |
| `opt.duplex.half` | Half duplex | Half duplex |
| `opt.duplex.full` | Full duplex | Full duplex |

### 4. “Hubungkan” for Connect matches Omarchy's Bluetooth panel; its network panel uses “Sambungkan”.

| Key | English | Current |
|---|---|---|
| `connect` | Connect | Hubungkan |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `field.gateway` | Gateway |
| `method.manual` | Manual |
| `halfDuplex` | half-duplex |
| `hw.vendor` | Vendor |
| `hw.product` | Model |
| `hw.driver` | Driver |
| `hw.firmware` | Firmware |
| `hw.port` | Port |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.mask` | Netmask |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpnproxy` | Proxy |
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
| `msg.missing_pairs` | Nothing to save | Tidak ada yang perlu disimpan |

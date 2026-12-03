# Malay (Bahasa Melayu) — `ms`

Catalog: [`i18n/ms.json`](../i18n/ms.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `other`.

## Choices to check

### 1. “Terowong” for tunnel.

| Key | English | Current |
|---|---|---|
| `ovpntun` | Tunnel | Terowong |

### 2. “Sifer” for cipher.

| Key | English | Current |
|---|---|---|
| `field.ovpn:data-ciphers` | Data ciphers | Sifer data |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | Sifer sandaran |

### 3. “Kunci prakongsi” for preshared key.

| Key | English | Current |
|---|---|---|
| `wg.psk` | Preshared key | Kunci prakongsi |

### 4. “Titik akhir” for endpoint.

| Key | English | Current |
|---|---|---|
| `wg.endpoint` | Endpoint (address:port) | Titik akhir (alamat:port) |

### 5. “Pemalam” for plugin.

| Key | English | Current |
|---|---|---|
| `about.pluginDir` | Plugin | Pemalam |

### 6. “dileraikan” for resolving names.

| Key | English | Current |
|---|---|---|
| `wg.allTrafficOnNoDns` | All internet traffic (IPv4 and IPv6) goes through the VPN. This connection has no DNS servers of its own, so names are still resolved by your network's DNS (add DNS in IPv4/IPv6 to avoid that). | Semua trafik internet (IPv4 dan IPv6) melalui VPN. Sambungan ini tiada pelayan DNS sendiri, jadi nama masih dileraikan oleh DNS rangkaian anda (tambah DNS dalam IPv4/IPv6 untuk mengelakkannya). |

### 7. “Offload” left in English.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload |
| `field.tso` | TCP segmentation offload (TSO) | Offload segmentasi TCP (TSO) |

### 8. “papan klip” for clipboard (Omarchy's network panel); its clipboard panel says “papan keratan”.

| Key | English | Current |
|---|---|---|
| `msg.copied` | Copied to the clipboard | Disalin ke papan klip |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `method.manual` | Manual |
| `hw.product` | Model |
| `hw.port` | Port |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `field.medium` | Medium |
| `wg.port` | port |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

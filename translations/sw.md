# Swahili (Kiswahili) — `sw`

Catalog: [`i18n/sw.json`](../i18n/sw.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. “Endpoint”, “checksum” and “Offloads” left in English.

| Key | English | Current |
|---|---|---|
| `wg.endpoint` | Endpoint (address:port) | Endpoint (anwani:mlango) |
| `field.rx` | Receive checksums | Checksum za kupokea |
| `hw.offloads` | Offloads | Offloads |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |

### 2. “Mahiri” for Advanced.

| Key | English | Current |
|---|---|---|
| `advanced` | Advanced | Mahiri |

### 3. “handaki” for tunnel.

| Key | English | Current |
|---|---|---|
| `ovpntun` | Tunnel | Handaki |

### 4. “Badilisha faili…” for Replace…, to tell it apart from Change….

| Key | English | Current |
|---|---|---|
| `ovpn.replace` | Replace… | Badilisha faili… |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `halfDuplex` | half-duplex |
| `hw.offloads` | Offloads |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.mask` | Netmask |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `wg.psk` | Preshared key | Ufunguo ulioshirikiwa awali |

# Sinhala (සිංහල) — `si`

Catalog: [`i18n/si.json`](../i18n/si.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. උමග for tunnel.

| Key | English | Current |
|---|---|---|
| `ovpntun` | Tunnel | උමග |

### 2. පේනුව for plugin is a less common term.

| Key | English | Current |
|---|---|---|
| `about.pluginDir` | Plugin | පේනුව |

### 3. ද්වාරය for gateway (Omarchy's word).

| Key | English | Current |
|---|---|---|
| `field.gateway` | Gateway | ද්වාරය |

### 4. offload, checksum, auto-negotiation, Netmask and metric left in English.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |
| `field.rx` | Receive checksums | ලැබීමේ checksum |
| `hw.autoneg` | Auto-negotiation | Auto-negotiation |
| `ip.mask` | Netmask | Netmask |
| `metric` | metric %1 | metric %1 |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `halfDuplex` | half-duplex |
| `hw.autoneg` | Auto-negotiation |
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
| `metric` | metric %1 |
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
| `msg.bt_off` | Bluetooth off | Bluetooth ක්‍රියාවිරහිතයි |
| `devState.unavailable` | no cable / off | කේබලයක් නැත / ක්‍රියාවිරහිතයි |

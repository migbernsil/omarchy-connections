# French (Français) — `fr`

Catalog: [`i18n/fr.json`](../i18n/fr.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- A regular space is used before `?` and `:`, not a narrow no-break space.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `many`, `other`.

## Choices to check

### 1. “Extension” for Plugin.

| Key | English | Current |
|---|---|---|
| `about.pluginDir` | Plugin | Extension |

### 2. “Déchargement(s)” for offloads.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Déchargements |
| `field.tso` | TCP segmentation offload (TSO) | Déchargement de segmentation TCP (TSO) |

### 3. “Point de terminaison” for Endpoint.

| Key | English | Current |
|---|---|---|
| `wg.endpoint` | Endpoint (address:port) | Point de terminaison (adresse:port) |

### 4. “Débit” for speed.

| Key | English | Current |
|---|---|---|
| `hw.speedNow` | Negotiated speed | Débit négocié |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `active` | Active |
| `field.connection.interface-name` | Interface |
| `field.routes` | Routes |
| `halfDuplex` | half-duplex |
| `hw.interface` | Interface |
| `hw.port` | Port |
| `hw.signal` | Signal |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `ip.interface` | Interface |
| `routes` | Routes |
| `activeRoute` | active |
| `about.version` | Version %1 |
| `wg.port` | port |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:fragment-size` | Fragmentation |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:compress` | Compression |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.1` | 1 (client) |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.client` | Client |
| `ovpn.otherCount` | %1 option(s) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `liveNow` | In use now: %1 | En cours d'utilisation : %1 |
| `field.feature-tx` | Send checksums | Sommes de contrôle en envoi |
| `field.tx` | Send checksums | Sommes de contrôle en envoi |

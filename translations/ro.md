# Romanian (Română) — `ro`

Catalog: [`i18n/ro.json`](../i18n/ro.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Informal, like Omarchy's Romanian.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `few`, `other`.

## Choices to check

### 1. “Endpoint” left untranslated.

| Key | English | Current |
|---|---|---|
| `wg.endpoint` | Endpoint (address:port) | Endpoint (adresă:port) |

### 2. Full/half duplex left in English.

| Key | English | Current |
|---|---|---|
| `field.duplex` | Duplex | Duplex |
| `opt.duplex.half` | Half duplex | Half duplex |
| `opt.duplex.full` | Full duplex | Full duplex |

### 3. “Offload-uri”.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload-uri |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |

### 4. Plural uses one/few/other (“%1 de conexiuni” from 20 up).

| Key | English | Current |
|---|---|---|
| `showMoreConns` | one: Show %1 more connection · other: Show %1 more connections | one: Afișează încă %1 conexiune · few: Afișează încă %1 conexiuni · other: Afișează încă %1 de conexiuni |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `general` | General |
| `hardware` | Hardware |
| `field.gateway` | Gateway |
| `method.manual` | Manual |
| `halfDuplex` | half-duplex |
| `hw.product` | Model |
| `hw.driver` | Driver |
| `hw.firmware` | Firmware |
| `hw.port` | Port |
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
| `activeConnections` | Active |
| `about.pluginDir` | Plugin |
| `wg.peer` | Server |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:mssfix` | MSS fix |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.0` | 0 (server) |
| `opt.ovpn:ta-dir.1` | 1 (client) |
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
| `msg.bt_trust` | Device trusted | Dispozitiv marcat ca de încredere |
| `field.feature-tx` | Send checksums | Sume de control la trimitere |
| `field.tx` | Send checksums | Sume de control la trimitere |
| `vpnAuth.saveCreds` | Save credentials | Salvează datele de autentificare |

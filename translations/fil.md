# Filipino (Filipino) — `fil`

Catalog: [`i18n/fil.json`](../i18n/fil.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. A lot of English, as is normal in Filipino (credentials, Authentication, Advanced, Settings…).

| Key | English | Current |
|---|---|---|
| `field.ovpn:creds` | Credentials | Credentials |
| `advanced` | Advanced | Advanced |

### 2. “Wired” kept in English.

| Key | English | Current |
|---|---|---|
| `wired` | Wired | Wired |

### 3. “Di-wasto” for Invalid.

| Key | English | Current |
|---|---|---|
| `msg.invalid_psk` | Invalid preshared key (44 characters ending in =) | Di-wastong preshared key (44 na character na nagtatapos sa =) |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `wired` | Wired |
| `btNetwork` | Bluetooth network |
| `hardware` | Hardware |
| `field.connection.interface-name` | Interface |
| `field.gateway` | Gateway |
| `halfDuplex` | half-duplex |
| `advanced` | Advanced |
| `hw.vendor` | Vendor |
| `hw.interface` | Interface |
| `hw.driver` | Driver |
| `hw.firmware` | Firmware |
| `hw.link` | Link |
| `hw.autoneg` | Auto-negotiation |
| `hw.port` | Port |
| `hw.network` | Network |
| `hw.frequency` | Frequency |
| `hw.signal` | Signal |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `field.feature-tso` | TCP segmentation offload (TSO) |
| `field.feature-gso` | Generic segmentation offload (GSO) |
| `field.feature-gro` | Generic receive offload (GRO) |
| `field.tso` | TCP segmentation offload (TSO) |
| `field.gso` | Generic segmentation offload (GSO) |
| `field.gro` | Generic receive offload (GRO) |
| `field.band` | Band |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.address` | Address |
| `ip.mask` | Netmask |
| `ip.interface` | Interface |
| `backupRoute` | backup |
| `metric` | metric %1 |
| `field.medium` | Medium |
| `medium.fiber` | Fiber |
| `medium.virtual` | Virtual (tunnel) |
| `medium.cable` | Cable |
| `about.system` | System |
| `about.pluginDir` | Plugin |
| `about.settingsFile` | Settings |
| `vpnAuth.user` | Username |
| `vpnAuth.password` | Password |
| `wg.peer` | Server |
| `wg.endpoint` | Endpoint (address:port) |
| `wg.psk` | Preshared key |
| `wg.port` | port |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `field.ovpn:connection-type` | Authentication |
| `field.ovpn:creds` | Credentials |
| `field.ovpn:ca` | CA certificate |
| `field.ovpn:cert` | Client certificate |
| `field.ovpn:key` | Private key |
| `field.ovpn:ta` | TLS-Auth key |
| `field.ovpn:tls-crypt` | TLS-Crypt key |
| `field.ovpn:tls-crypt-v2` | TLS-Crypt-v2 key |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:mssfix` | MSS fix |
| `field.ovpn:fragment-size` | Fragmentation |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:proxy-server` | Proxy server |
| `field.ovpn:compress` | Compression |
| `field.ovpn:tls-remote` | tls-remote |
| `field.ovpn:static-key` | Static key |
| `ovpn.default` | Default |
| `opt.ovpn:ta-dir.0` | 0 (server) |
| `opt.ovpn:ta-dir.1` | 1 (client) |
| `opt.ovpn:comp-lzo.adaptive` | Adaptive |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.server` | Server |
| `opt.ovpn:ns-cert-type.client` | Client |
| `vpnAuth.code` | Verification code |
| `field.ovpn:dev` | Tunnel device |
| `field.wifi:psk` | Password |
| `field.wifi:eap` | Authentication |
| `field.wifi:phase2` | Inner authentication |
| `field.wifi:identity` | Username |
| `field.wifi:password` | Password |
| `field.wifi:privkey` | Private key |
| `field.wifi:ca` | CA certificate |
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
| `field.feature-tx` | Send checksums | Mga checksum sa pagpapadala |
| `field.tx` | Send checksums | Mga checksum sa pagpapadala |

# Italian (Italiano) — `it`

Catalog: [`i18n/it.json`](../i18n/it.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `many`, `other`.

## Choices to check

### 1. “Rotte” for routes.

| Key | English | Current |
|---|---|---|
| `routes` | Routes | Rotte |

### 2. “Cifrario/Cifrari” for ciphers.

| Key | English | Current |
|---|---|---|
| `field.ovpn:data-ciphers` | Data ciphers | Cifrari dei dati |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | Cifrario di riserva |

### 3. “Offload” and “Magic packet” left in English.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload |
| `field.tso` | TCP segmentation offload (TSO) | Offload segmentazione TCP (TSO) |
| `opt.wake-on-lan.magic` | Magic packet | Magic packet |

### 4. “profilo/i” and “opzione/i” for profile(s) and option(s).

| Key | English | Current |
|---|---|---|
| `ethAdd.profiles` | %1 profile(s) | %1 profilo/i |
| `ovpn.otherCount` | %1 option(s) | %1 opzione/i |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hardware` | Hardware |
| `field.gateway` | Gateway |
| `halfDuplex` | half-duplex |
| `hw.driver` | Driver |
| `hw.firmware` | Firmware |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `about.pluginDir` | Plugin |
| `vpnAuth.password` | Password |
| `wg.peer` | Server |
| `ovpnserver` | Server |
| `ovpntun` | Tunnel |
| `ovpnproxy` | Proxy |
| `ovpnold` | Obsolete |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.0` | 0 (server) |
| `opt.ovpn:ta-dir.1` | 1 (client) |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.server` | Server |
| `opt.ovpn:ns-cert-type.client` | Client |
| `field.wifi:psk` | Password |
| `field.wifi:password` | Password |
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
| `field.link.mode` | Link speed | Velocità del collegamento |
| `opt.ovpn:comp-lzo.no-by-default` | Off by default | Disattivata per impostazione predefinita |

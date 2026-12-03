# Irish (Gaeilge) — `ga`

Catalog: [`i18n/ga.json`](../i18n/ga.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- “Yes”/“No” are “Tá”/“Níl”.
- Plural categories used (from Omarchy's `plural.jq`): `one`, `two`, `few`, `many`, `other`.

## Choices to check

### 1. The title “Ceangail” (Connections) is spelled the same as the Connect button.

| Key | English | Current |
|---|---|---|
| `title` | Connections | Ceangail |
| `connect` | Connect | Ceangail |

### 2. “Díluchtú” for offload.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Díluchtuithe |
| `field.tso` | TCP segmentation offload (TSO) | Díluchtú deighilte TCP (TSO) |

### 3. “Dochtearraí” for firmware.

| Key | English | Current |
|---|---|---|
| `hw.firmware` | Firmware | Dochtearraí |

### 4. Check how the noun changes after the number in each plural form.

| Key | English | Current |
|---|---|---|
| `showMoreConns` | one: Show %1 more connection · other: Show %1 more connections | one: Taispeáin %1 cheangal eile · two: Taispeáin %1 cheangal eile · few: Taispeáin %1 cheangal eile · many: Taispeáin %1 gceangal eile · other: Taispeáin %1 ceangal eile |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `hw.port` | Port |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.wake-on-lan.magic` | Magic packet |
| `wg.port` | port |
| `field.ovpn:auth` | HMAC (auth) |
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
| `editProfile` | Edit profile | Cuir an phróifíl in eagar |
| `about.homepage` | Project page | Leathanach an tionscadail |
| `field.ovpn:proxy-port` | Proxy port | Port an tseachfhreastalaí |
| `field.ovpn:http-proxy-username` | Proxy username | Ainm úsáideora an tseachfhreastalaí |
| `field.ovpn:proxy-retry` | Retry if it fails | Bain triail eile as má theipeann air |
| `opt.ovpn:comp-lzo.no-by-default` | Off by default | Múchta de réir réamhshocraithe |
| `field.ovpn:proxypass` | Proxy password | Pasfhocal an tseachfhreastalaí |
| `vpnAuth.proxyPass` | Proxy password | Pasfhocal an tseachfhreastalaí |

# Tamil (தமிழ்) — `ta`

Catalog: [`i18n/ta.json`](../i18n/ta.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `other`.

## Choices to check

### 1. சுரங்கம் for tunnel, மறையாக்கம் for cipher.

| Key | English | Current |
|---|---|---|
| `ovpntun` | Tunnel | சுரங்கம் |
| `field.ovpn:data-ciphers` | Data ciphers | தரவு மறையாக்கங்கள் |
| `field.ovpn:data-ciphers-fallback` | Fallback cipher | மாற்று மறையாக்கம் |

### 2. Several network terms left in English (offload, checksum, auto-negotiation, duplex, Proxy, endpoint, metric, Netmask).

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offload கள் |
| `field.tso` | TCP segmentation offload (TSO) | TCP segmentation offload (TSO) |
| `field.rx` | Receive checksums | பெறுதல் checksum கள் |
| `hw.autoneg` | Auto-negotiation | Auto-negotiation |
| `ovpnproxy` | Proxy | Proxy |
| `field.ovpn:proxy-server` | Proxy server | Proxy சேவையகம் |
| `wg.endpoint` | Endpoint (address:port) | Endpoint (முகவரி:போர்ட்) |

### 3. The “(கள்)” ending imitates the English “(s)”.

| Key | English | Current |
|---|---|---|
| `ethAdd.profiles` | %1 profile(s) | %1 சுயவிவரம்(கள்) |
| `ovpn.otherCount` | %1 option(s) | %1 விருப்பம்(கள்) |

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
| `ovpnproxy` | Proxy |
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
| `restored` | Backup restored | காப்புப்பிரதி மீட்டமைக்கப்பட்டது |
| `noNetworks` | No networks found. Use Search. | வலையமைப்புகள் எதுவும் இல்லை. தேடு என்பதைப் பயன்படுத்தவும். |
| `msg.restored` | Backup restored | காப்புப்பிரதி மீட்டமைக்கப்பட்டது |
| `msg.bt_pair` | Device paired | சாதனம் இணை சேர்க்கப்பட்டது |
| `msg.bt_trust` | Device trusted | சாதனம் நம்பகமானதாக்கப்பட்டது |
| `keepBackups` | Backups to keep | வைக்க வேண்டிய காப்புப்பிரதிகள் |
| `backupsOff` | None (backups off) | எதுவுமில்லை (காப்புப்பிரதி அணைப்பில்) |
| `msg.backup_deleted` | Backup deleted | காப்புப்பிரதி நீக்கப்பட்டது |
| `msg.vpn_imported` | VPN imported: %1 | VPN இறக்குமதி செய்யப்பட்டது: %1 |
| `wg.pskNone` | None (optional) | எதுவுமில்லை (விருப்பத்தேர்வு) |
| `msg.exported` | Exported to %1 | %1 க்கு ஏற்றுமதி செய்யப்பட்டது |
| `wifi.secretSaved` | Saved — type to change | சேமிக்கப்பட்டது — மாற்றத் தட்டச்சு செய்யவும் |

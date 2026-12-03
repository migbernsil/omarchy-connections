# Catalan (Català) — `ca`

Catalog: [`i18n/ca.json`](../i18n/ca.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `many`, `other`.

## Choices to check

### 1. “Connector” for Plugin.

| Key | English | Current |
|---|---|---|
| `about.pluginDir` | Plugin | Connector |

### 2. “Servidor intermediari” / “intermediari” for Proxy.

| Key | English | Current |
|---|---|---|
| `ovpnproxy` | Proxy | Servidor intermediari |
| `field.ovpn:proxy-server` | Proxy server | Servidor intermediari |

### 3. “Microprogramari” for Firmware.

| Key | English | Current |
|---|---|---|
| `hw.firmware` | Firmware | Microprogramari |

### 4. “Còpia/Còpies de seguretat”, sometimes shortened to “còpia” to fit.

| Key | English | Current |
|---|---|---|
| `backups` | Backups | Còpies de seguretat |
| `keepBackups` | Backups to keep | Còpies a conservar |

### 5. “opció/opcions” for option(s).

| Key | English | Current |
|---|---|---|
| `ovpn.otherCount` | %1 option(s) | %1 opció/opcions |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `general` | General |
| `method.manual` | Manual |
| `halfDuplex` | half-duplex |
| `hw.product` | Model |
| `hw.port` | Port |
| `hw.offloads` | Offloads |
| `field.wake-on-lan` | Wake-on-LAN |
| `medium.cable` | Cable |
| `wg.port` | port |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:ta-dir.1` | 1 (client) |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.ovpn:ns-cert-type.client` | Client |
| `opt.wifi:security.wpa-psk` | WPA/WPA2 Personal |
| `opt.wifi:security.sae` | WPA3 Personal |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

## Much longer than the English

Short labels that grew a lot. They may be cut or wrap in the panel; a shorter wording would help.

| Key | English | Current |
|---|---|---|
| `msg.invalid_backup` | Invalid backup | Còpia de seguretat no vàlida |
| `field.feature-tx` | Send checksums | Sumes de verificació en enviar |
| `field.tx` | Send checksums | Sumes de verificació en enviar |
| `msg.vpn_support_installed` | %1 support installed | S'ha instal·lat la compatibilitat amb %1 |
| `field.ovpn:proxypass` | Proxy password | Contrasenya de l'intermediari |
| `vpnAuth.proxyPass` | Proxy password | Contrasenya de l'intermediari |

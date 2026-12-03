# Portuguese (Brazil) (Português (Brasil)) — `pt-BR`

Catalog: [`i18n/pt-BR.json`](../i18n/pt-BR.json). Reference: [`i18n/en.json`](../i18n/en.json).

This translation was machine-assisted and has not yet been reviewed by a native speaker. Common words (Connect, Forget, Pair, Cancel, Save…) were taken from Omarchy's own catalog for this language, so the plugin reads like the rest of the shell. Corrections are welcome as a pull request or an issue.

## Conventions

- Plural categories used (from Omarchy's `plural.jq`): `one`, `many`, `other`.

## Choices to check

### 1. “Backup” kept as a loanword.

| Key | English | Current |
|---|---|---|
| `backups` | Backups | Backups |
| `keepBackups` | Backups to keep | Backups a manter |

### 2. “Cabeada” for Wired.

| Key | English | Current |
|---|---|---|
| `wired` | Wired | Cabeada |

### 3. “Offload” left untranslated.

| Key | English | Current |
|---|---|---|
| `hw.offloads` | Offloads | Offloads |
| `field.tso` | TCP segmentation offload (TSO) | Offload de segmentação TCP (TSO) |

### 4. “falsificado” for a spoofed MAC.

| Key | English | Current |
|---|---|---|
| `macSpoofed` | spoofed | falsificado |

## Same as English

These strings are identical to the English. Most are technical terms kept on purpose; translate any that have an established word in your language.

| Key | Text |
|---|---|
| `backups` | Backups |
| `hardware` | Hardware |
| `field.connection.interface-name` | Interface |
| `field.gateway` | Gateway |
| `method.manual` | Manual |
| `halfDuplex` | half-duplex |
| `hw.interface` | Interface |
| `hw.driver` | Driver |
| `hw.firmware` | Firmware |
| `hw.link` | Link |
| `hw.offloads` | Offloads |
| `field.duplex` | Duplex |
| `field.wake-on-lan` | Wake-on-LAN |
| `opt.duplex.full` | Full duplex |
| `opt.duplex.half` | Half duplex |
| `opt.wake-on-lan.magic` | Magic packet |
| `ip.interface` | Interface |
| `about.pluginDir` | Plugin |
| `about.backupsDir` | Backups |
| `ovpnproxy` | Proxy |
| `field.ovpn:auth` | HMAC (auth) |
| `field.ovpn:ping` | Ping (s) |
| `field.ovpn:tls-remote` | tls-remote |
| `opt.ovpn:dev-type.tun` | tun (IP) |
| `opt.ovpn:dev-type.tap` | tap (Ethernet) |
| `opt.wifi:security.owe` | Enhanced Open (OWE) |
| `opt.wifi:phase2.mschapv2` | MSCHAPv2 |
| `opt.wifi:phase2.mschap` | MSCHAP |
| `opt.wifi:phase2.chap` | CHAP |

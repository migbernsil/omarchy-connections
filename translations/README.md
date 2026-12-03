# Translation review

The plugin ships a catalog for every language Omarchy supports. English ([`i18n/en.json`](../i18n/en.json)) is the reference, and Portuguese (`pt`) was written and reviewed by the author. The others were machine-assisted, using Omarchy's own catalogs for the common words, and still need a native speaker's review.

Each file below lists the choices the translator was unsure about, the strings left identical to English, and labels that grew much longer than the English. Every entry shows the key, the English text and the current translation.

## How to help

1. Open the file for your language and check the entries.
2. Edit `i18n/<code>.json` and open a pull request, or open an issue with your suggestions.
3. Keep `%1`, `%2` and the icons exactly as they are. Plural entries are objects keyed by the CLDR categories Omarchy uses (`one`, `few`, `other`…).
4. Run `python3 translations/check_i18n.py <code>` before sending a pull request.

Anything else is welcome too: a word that reads oddly, a better term, a wrong tone.

## Languages

| Language | Code | Choices to check | Same as English | Much longer |
|---|---|---|---|---|
| [Arabic (العربية)](ar.md) | `ar` | 3 | 21 | 2 |
| [Bengali (বাংলা)](bn.md) | `bn` | 3 | 14 | 2 |
| [Bulgarian (Български)](bg.md) | `bg` | 3 | 20 | 9 |
| [Catalan (Català)](ca.md) | `ca` | 5 | 22 | 6 |
| [Chinese (Simplified) (简体中文)](zh-CN.md) | `zh-CN` | 2 | 9 | 0 |
| [Chinese (Traditional) (繁體中文)](zh-TW.md) | `zh-TW` | 3 | 10 | 0 |
| [Croatian (Hrvatski)](hr.md) | `hr` | 2 | 23 | 4 |
| [Czech (Čeština)](cs.md) | `cs` | 3 | 27 | 1 |
| [Danish (Dansk)](da.md) | `da` | 2 | 46 | 2 |
| [Dutch (Nederlands)](nl.md) | `nl` | 2 | 50 | 2 |
| [Estonian (Eesti)](et.md) | `et` | 3 | 23 | 2 |
| [Filipino (Filipino)](fil.md) | `fil` | 3 | 91 | 2 |
| [Finnish (Suomi)](fi.md) | `fi` | 4 | 14 | 1 |
| [French (Français)](fr.md) | `fr` | 4 | 32 | 3 |
| [German (Deutsch)](de.md) | `de` | 3 | 34 | 1 |
| [Greek (Ελληνικά)](el.md) | `el` | 3 | 19 | 5 |
| [Hebrew (עברית)](he.md) | `he` | 2 | 25 | 0 |
| [Hindi (हिन्दी)](hi.md) | `hi` | 3 | 14 | 0 |
| [Hungarian (Magyar)](hu.md) | `hu` | 4 | 27 | 7 |
| [Icelandic (Íslenska)](is.md) | `is` | 5 | 14 | 0 |
| [Indonesian (Bahasa Indonesia)](id.md) | `id` | 4 | 32 | 1 |
| [Irish (Gaeilge)](ga.md) | `ga` | 4 | 16 | 8 |
| [Italian (Italiano)](it.md) | `it` | 4 | 35 | 2 |
| [Japanese (日本語)](ja.md) | `ja` | 2 | 9 | 0 |
| [Korean (한국어)](ko.md) | `ko` | 1 | 10 | 0 |
| [Latvian (Latviešu)](lv.md) | `lv` | 3 | 14 | 3 |
| [Lithuanian (Lietuvių)](lt.md) | `lt` | 5 | 13 | 9 |
| [Malay (Bahasa Melayu)](ms.md) | `ms` | 8 | 16 | 0 |
| [Norwegian (Norsk)](no.md) | `no` | 3 | 38 | 0 |
| [Persian (فارسی)](fa.md) | `fa` | 2 | 20 | 0 |
| [Polish (Polski)](pl.md) | `pl` | 3 | 19 | 1 |
| [Portuguese (Brazil) (Português (Brasil))](pt-BR.md) | `pt-BR` | 4 | 29 | 0 |
| [Romanian (Română)](ro.md) | `ro` | 4 | 42 | 4 |
| [Russian (Русский)](ru.md) | `ru` | 3 | 13 | 3 |
| [Serbian (Српски)](sr.md) | `sr` | 3 | 20 | 2 |
| [Sinhala (සිංහල)](si.md) | `si` | 4 | 28 | 2 |
| [Slovak (Slovenčina)](sk.md) | `sk` | 3 | 25 | 3 |
| [Slovenian (Slovenščina)](sl.md) | `sl` | 4 | 15 | 4 |
| [Spanish (Mexico) (Español (México))](es-MX.md) | `es-MX` | 2 | 21 | 0 |
| [Swahili (Kiswahili)](sw.md) | `sw` | 4 | 22 | 1 |
| [Swedish (Svenska)](sv.md) | `sv` | 2 | 41 | 2 |
| [Tamil (தமிழ்)](ta.md) | `ta` | 3 | 29 | 12 |
| [Thai (ไทย)](th.md) | `th` | 1 | 23 | 0 |
| [Turkish (Türkçe)](tr.md) | `tr` | 3 | 15 | 2 |
| [Ukrainian (Українська)](uk.md) | `uk` | 3 | 13 | 3 |
| [Urdu (اردو)](ur.md) | `ur` | 3 | 21 | 1 |
| [Uzbek (Oʻzbekcha)](uz.md) | `uz` | 4 | 25 | 4 |
| [Vietnamese (Tiếng Việt)](vi.md) | `vi` | 4 | 16 | 0 |

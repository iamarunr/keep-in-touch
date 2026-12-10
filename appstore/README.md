# App Store page

Everything that goes into App Store Connect for Been a While, one folder per language.
The English is the original. The other nine were translated by Claude and have not been read by
a native speaker; see `TRANSLATION-NOTES.md` before they go live.

## Per language (the folders)

| File | App Store Connect field | Limit |
|---|---|---|
| `name.txt` | Name | 30 |
| `subtitle.txt` | Subtitle | 30 |
| `promotional_text.txt` | Promotional Text | 170 |
| `keywords.txt` | Keywords | 100 |
| `description.txt` | Description | 4000 |
| `release_notes.txt` | What's New in This Version | 4000 |
| `screenshot_captions.txt` | Not a field: the line above each of the five screenshots, if captions are added | |

The folder names are App Store Connect's language codes, so the folders can be uploaded as they
are with `fastlane deliver` (as its `metadata` folder) or pasted by hand.

## Once, for every language

| Field | Value |
|---|---|
| Primary category | Productivity |
| Secondary category | Lifestyle |
| Age rating | 4+ (every answer in the questionnaire is "None") |
| Price | Free |
| App Privacy | Data Not Collected |
| Copyright | the developer's name and the year |
| Privacy Policy URL | needed before submission; not written yet |
| Support URL | needed before submission; not written yet |

"Data Not Collected" is true of this build: there is no server, no analytics, no advertising and
no code from another company. People and notes are kept on the device and in the person's own
iCloud, which Apple does not count as collection by the developer.

## Screenshots

`screenshots/` holds plain captures from the simulators, in English, at the sizes the App Store
asks for: iPhone 6.9-inch (1320 × 2868), iPad 13-inch (2064 × 2752) and Apple Watch. A Mac set
needs the Mac app run on a Mac, which hasn't been done. The other languages need their own
captures; the app's demo people (`-seedDemo`) and the language launch arguments
(`-AppleLanguages "(de)" -AppleLocale de_DE`) make that a repeat of the same steps.

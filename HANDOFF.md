# Been a While (Keep in Touch) — handoff

_Last updated: 2026-12-10_

## What this is

**Been a While** is a native app for staying in touch with people a few at a time: iPhone first, then iPad, Mac and Apple Watch. It is headed for the public App Store (free, TestFlight beta first), listed as "Been a While: Keep in Touch". The folder, Xcode project, Swift package and bundle ID keep the KeepInTouch name.

The older **web app** (Keep in Touch, https://keep-in-touch-d58.pages.dev/) is still live from `main` and unchanged. The user has decided to scrap it; that has not been carried out yet (see Open items).

## Stack and layout

```
ios/KeepInTouch/          the SwiftUI app (iOS 26+, macOS 26+), SwiftData + CloudKit, no third-party code
ios/Widgets/              the widget extension (target BeenAWhileWidgets, iPhone and iPad only)
ios/Common/               compiled into both the app and the widgets
ios/Watch/                the Watch app (target BeenAWhileWatch, watchOS 26+), carried inside the iPhone app
ios/WatchFace/            the Watch's widget extension (target BeenAWhileWatchFace): watch face and Smart Stack
ios/WatchCommon/          compiled into both Watch targets
ios/UITests/              Apple's accessibility audit, walked through the main screens (target BeenAWhileUITests)
ios/KeepInTouchCore/      Swift package: the rules with no UI, tested with `swift test`
ios/KeepInTouch.xcodeproj folder-synced groups: new files in those seven folders need no project edits
ios/design/               the icon's SVG sources
appstore/                 the App Store page: one folder of text per language, screenshots, notes for native reviewers
ios/Local.xcconfig        gitignored: team ID and APP_BUNDLE_ID
design/                   the signed-off design boards (PNG), their one HTML source, and build/ (simulator screenshots)
index.html, store.js, sw.js, tests/   the web app (frozen)
```

Files, by job:
- `Common/`: `Models.swift` (`Person`, `CheckIn`), `Store.swift` (`Storage`: where the data file is, opening it, the one-time move into the app group), `Settings.swift` (`Keys`), `Theme.swift` (Ember colours, `WarmthRing`, button styles, `Wording`), `TodayList.swift` (the list, `AppLink`, `QuickLog` for marking someone from a widget or Siri, with Undo), `WidgetActions.swift` (the two intents behind a widget's circle), `PlatformCommon.swift` (colours and the shared place).
- `Widgets/TodayWidget.swift`: one widget, "Today", in five sizes: small, wide (with circles to tap), and the three Lock Screen ones.
- `KeepInTouch/`: `WideView.swift` (iPad and Mac: sidebar, list, person side by side), `Shared.swift` (`PersonCard`, `PersonRow`, `PersonLink`, `ColumnTitle`, `GotInTouchSheet`, `LaterBar`, `SearchField`, `Reach`), `TodayView.swift`, `PersonView.swift` (also Edit, Remove, History), `PeopleView.swift`, `AddViews.swift`, `SettingsView.swift`, `Reminders.swift` (the daily reminder and its two choices), `Router.swift` (requests from a reminder, widget or Siri to show Today or a person), `Siri.swift` (three actions for Siri and Shortcuts), `Sync.swift`, `MenuBar.swift` (Mac), `Platform.swift`, `DemoData.swift`.
- Watch: `Watch/WatchApp.swift`, `Watch/WatchScreens.swift` (Today, a person, the result with Undo), `Watch/WatchStore.swift` (`WatchStore`: what the screens show and do; `PhoneLink`: the line to the iPhone), `WatchFace/FaceWidget.swift` (round, wide, corner and one-line slots), `WatchCommon/WatchData.swift` (what the Watch keeps, the wording for empty days, demo data for the simulator). The iPhone's side is `KeepInTouch/WatchLink.swift`.
- The two Watch targets also compile `Common/`, except the five files that need the database (`Models`, `Store`, `Settings`, `TodayList`, `WidgetActions`); the exceptions are listed in the project file. So `Theme.swift` and `PlatformCommon.swift` must stay free of `Person`.
- Core: `Rules.swift` (`Elapsed`, `Warmth`, `Birthday`, `DailyList`, `Later`, `Evening`, `LookBack`, arrivals), `WatchSync.swift` (what the iPhone sends the Watch, what a tap on the Watch does, how the two are reconciled), `Tier.swift` (groups and paces, as numbers), `Schedule.swift`, `Day.swift`, `ReachOut.swift`, `WebBackup.swift` (backup read and write). The package holds no wording: the words for groups, paces and times are in `Common/Theme.swift` (`Wording`, `Tier.label`, `Cadences.every` and `about`).
- Languages: `Common/Localizable.xcstrings` is the one catalog for the app, the widgets and both Watch targets (English plus German, Spanish, French, Italian, Brazilian Portuguese, Japanese, Korean, Simplified Chinese, Hindi). `KeepInTouch/AppShortcuts.xcstrings` holds the five Siri phrases and `KeepInTouch/InfoPlist.xcstrings` the Contacts permission text.

## Run it

```bash
cd ios/KeepInTouchCore && swift test
```

Build and run from Xcode (`ios/KeepInTouch.xcodeproj`), or with `xcodebuild -scheme KeepInTouch` for a simulator. Debug launch arguments for the **simulator only**: `-seedDemo` (an ordinary day), `-seedMany` (more than the day's limit), `-seedDayOne` (just set up). Never use them on the Mac build: it is signed in to iCloud and they would sync into real data.

Accessibility audit, on an iPhone simulator with no Been a While data on it (it adds the demo people):

```bash
cd ios && xcodebuild test -project KeepInTouch.xcodeproj -scheme KeepInTouch -only-testing:BeenAWhileUITests -parallel-testing-enabled NO -destination "platform=iOS Simulator,name=iPhone 16 Pro Max"
```

To see another language in a simulator, launch with `-AppleLanguages "(de)" -AppleLocale de_DE`.

Watch: scheme `BeenAWhileWatch` on a Watch simulator (the watchOS 27.2 simulator was installed on 2026-12-10). Building `KeepInTouch` for iPhone or iPad builds the Watch app too and puts it inside. To test the link, pair a Watch simulator with an iPhone simulator (`xcrun simctl pair <watch> <phone>`), install each app on its own simulator and run both. The Watch app's own debug arguments, for a Watch with no iPhone to hear from: `-seedDemo`, `-seedDone`, `-seedEmpty`, `-seedNothing`.

Web app: `npm test` (starts `tests/serve.py`).

## Deploy

- iOS/Mac: nothing is published. Builds run from Xcode on the user's devices. Before any TestFlight build, the CloudKit schema has to be deployed to production in the CloudKit console; five `Person` fields were added on 2026-12-09 (`ownPace`, `birthdayMonth`, `birthdayDay`, `howMet`, `laterOn`).
- The first build on a real iPhone after stage 5 needs the app group `group.<bundle ID>`. With automatic signing Xcode registers it when the user builds; it may ask once.
- Web: push to `main`, Cloudflare Pages deploys by itself. A push to any other branch builds a preview of the web app at its own address (GitHub shows it as the "Cloudflare Pages" check on the commit) and leaves the live site alone.

## Current state

The design was signed off on 2026-12-09 (seven boards in `design/been-a-while-ember-*.png`, look "Ember"). Building was in eight stages; **all eight are on `main`** (`b8240ca`, merged on 2026-12-10 as `abe1a61` through pull request 1). The branch `ember-redesign` still exists on GitHub and is no longer needed:

1. Rules and look: groups (Family, Close friends, Colleagues, Other; stored as tiers A to D), a person's own pace, the ring, time wording that rounds down, a capped daily list, Later (one week, with Undo), birthdays, first-day arrivals.
2. Daily loop: Today in every state, Person, the "Did you get in touch?" sheet, the quiet finish.
3. Adding people: welcome, contacts explainer, searchable chooser with suggestions, one group or a group each, add by hand.
4. People, Edit, Remove, Settings (groups, reminder, people per day, hide names, iCloud status, backup and restore, Look back, privacy, help).
5. Outside the app: the reminder's two choices ("Open today's list", "Remind me this evening": 7 pm, or an hour later once it's past 6); widgets (small, wide with a circle per person and a 60-second Undo, three Lock Screen sizes); Siri and Shortcuts actions ("Today's list", "I got in touch", "Open today's list"); links from a widget or reminder into Today or a person.

6. iPad and Mac: at full width the app is three columns (`WideView`): a sidebar (Today, People, the four groups, Settings at the foot), the chosen list with search and add above it, and one person beside it with the ways to reach them in a row and "I got in touch" in the toolbar. The lists are the iPhone's own screens; they learn the layout from the `shownPerson` environment value and show a person instead of pushing their screen. Today moves on to the next person after Later or Remove. Settings is a sheet on iPad and its own window on Mac (also in the menu bar item). A narrow iPad window falls back to the iPhone's tabs.

7. Apple Watch: today's list; a person with "I got in touch" and "Later"; then the same screen says what happened ("Next reminder in about 2 months" or "Back on 17 December") with Undo, and returns to the list after 5 seconds (not while VoiceOver is on). Words only on a day with no one. The list is also a widget for the watch face and the Smart Stack. The Watch has no database: the iPhone sends it the people who could come up in the next two weeks, the Watch works out each day's list itself, and a tap is shown at once and sent to the iPhone, which saves it like any other (see Gotchas).

8. Launch work:
   - **Ten languages.** English plus nine translated by Claude, every one marked "needs review" in the catalog; no native speaker has read them. What each translator was unsure of is in `appstore/TRANSLATION-NOTES.md`; the voice and fixed terms are in `appstore/TRANSLATION-BRIEF.md`.
   - **Accessibility.** Apple's audit runs as a test over Today, a person, the "When were you in touch?" sheet, People, adding by hand, Settings and its five sub-screens. It found the small grey headings and footnotes too faint on the paper background (about 3.3 to 1); they now use the app's own secondary colour (5.6 to 1). "People per day" in Settings is stacked so it reads at the largest text sizes.
   - **Icon.** The board's almost-closed cream ring on coral, drawn as final artwork: default, dark and tinted for iPhone and iPad, a shaped one for Mac, and the Watch. Sources are `ios/design/icon*.svg`; the sheet is `design/been-a-while-icon.png`.
   - **App Store page.** `appstore/`: name, subtitle, promotional text, keywords, description and release notes in ten languages, the settings that apply to all of them, and plain English screenshots for iPhone 6.9-inch, iPad 13-inch and Watch.

Checked on 2026-12-10 for stage 8: 33 core tests pass (two wording tests left the package with the wording); iPhone, iPad, Mac and Watch builds succeed with all ten languages inside each, the widgets included; the iPhone app opened in German, Japanese and Hindi and the Watch app in German, all fully translated with nothing cut off on the screens seen (Today's finish screen on iPhone; the list and a person on the Watch). The audit passes at the usual text size. At the largest size it reports one thing on Settings it can't point to ("potentially inaccessible text", no element named), which is still unexplained. It also lists about fifty "text clipped" and "Dynamic Type" notes that it raises for ordinary rows which are whole on screen; those are kept as a list to look through, not as failures.

Not checked for stage 8: any language beyond those screens (long German on small widgets, the add flow, Settings); right-to-left, which none of the ten needs; VoiceOver itself, which needs a person listening on a device; the icon on a real Home Screen in tinted and clear styles; Siri recognising the phrases in other languages; the Mac icon in the Dock.

Checked on 2026-12-10 for stage 7, on a Watch Series 11 46mm simulator (watchOS 27.2) paired with the iPhone 13 Pro simulator: 35 core tests pass; the list arriving from the iPhone; "I got in touch", Later and Undo on the Watch each saved on the iPhone, with the iPhone's Today changing while open; a change on the iPhone reaching the Watch; a tap on the Watch with the iPhone app closed (the system started it and it saved); every empty-day screen; the wide widget in the Smart Stack and a tap on it opening the app; the person screen on the 42mm size; builds for iPhone, iPad, Mac (no Watch app inside, not launched) and a Watch release build.

Checked on 2026-12-09 on simulators (iPhone 13 Pro on iOS 27.1, iPad Pro 13-inch on iOS 27.0): 27 core tests pass; the app builds for iPhone, iPad and Mac (the Mac build has no widgets and was not launched). Stage 6 on iPad: landscape and portrait, light and dark; choosing people from Today, People and a group; search from Today finding someone not on the list; "I got in touch"; Later with its bar and the next person appearing; Settings as a sheet. The iPhone's Today, People and Person screens were re-checked and are unchanged. Stages 1 to 4: the first run, an ordinary day, a full list, saving a contact, Later and Undo, People, Settings, Edit, dark mode, the largest text size. Stage 5: an existing install's data moved into the app group with nothing lost; small and wide widgets in light and dark; the circle, Undo and the timed change to "That's everyone for today"; both Lock Screen widgets; widget links into a person; the reminder with its two choices, "Remind me this evening" scheduling one, and a tap on the reminder bringing Today forward; all three Shortcuts actions. Screenshots are in `design/build/`.

Not checked: anything on a real device; iOS 26 (no simulator installed: there a widget's circle saves from inside the widget, not the app, see Gotchas); the inline Lock Screen widget, a tinted or clear Home Screen, StandBy; the widgets with names hidden; Siri by voice; a reminder firing at its real time; VoiceOver; iCloud sync with the new fields; backup save and restore in the app; Look back with real history. For stage 6: **the Mac app has never been run** (it compiles; its window, toolbar search and Settings window are unseen); a narrow iPad window (Split View, Slide Over); arrow keys in the lists (rows are buttons, not a selectable list, so there is no keyboard selection yet); Remove and Edit on iPad; the largest text size on iPad.

For stage 7, not checked: a real Watch; the round, corner and one-line slots on a watch face (only the wide one was seen, in the Smart Stack); the face redrawing while the Watch app is closed; names hidden on the face; the list turning over at midnight on the Watch; the largest text size; VoiceOver; a Watch out of reach of the iPhone for a long time.

Still to build: Mac widgets (they need the Mac's data file moved into an app group, which wants a run on the real Mac first); App Store screenshots in the other nine languages and for Mac; the privacy and support pages.

## Recently shipped

No build of the redesign has been published: there is no TestFlight build. The code is on GitHub, which is a public repository.
- 2026-12-10 `abe1a61` — merged the whole Ember redesign, stages 1 to 8 (`b8240ca`), into `main`. The web app's tests passed first; the live web app redeployed unchanged (still version 8)

Last commits on `main`:
- 2026-11 `63b7d3e` — Mac: Open at login switch in Settings
- 2026-11 `98d0d63` — Today cards tappable
- 2026-11 `55c454d` — Mac build with a menu bar item
- 2026-11 `2980ab9` — iCloud sync for people, check-ins and settings
- 2026-11 `0bbedcf` — searchable contact list, missing-access explanation

## Open items

- [ ] Run the Mac app once from Xcode and say how it looks (or allow it to be launched here): the Mac layout is built from the iPad's but unseen — waiting on: the user
- [ ] Stage 6 differences from the board: the sidebar's selected row is coral only while the sidebar has focus (the system's behaviour), and Settings in the sidebar has an icon — waiting on: the user
- [ ] Try stages 1 to 6 on the phone and iPad and say what feels wrong. Before the first run, keep a backup from the old build (Settings, Back up and export): this build moves the data file — waiting on: the user
- [ ] The redesign was merged on the user's word before anything had run on a real device, so "try it on the phone and iPad" below is now the first real check of what is on `main`. The branch `ember-redesign` can be deleted on GitHub — waiting on: the user
- [ ] Two untracked files were left out of the commit because they predate the redesign: `.claude/launch.json` and `package-lock.json` — waiting on: the user (keep, commit or delete)
- [ ] Three stage 5 choices not on the boards: "Hide names in reminders" also hides names on the Lock Screen widgets; Siri phrases never contain a person's name (a person is picked from a list); Undo on the wide widget lasts 60 seconds — waiting on: the user
- [ ] Suggestions in the chooser use only what iOS exposes on a contact card (birthday, photo, nickname). The boards showed "Added this year" and "Brother", which iOS does not let an app read. Accept or redesign — waiting on: the user
- [ ] Two wordings not on the boards: the sheet opened by "I got in touch" is titled "When were you in touch?" with Save and Cancel; a "History" row lists earlier contacts — waiting on: the user
- [ ] The app is on the user's iPad (iPad Pro 11-inch, 4th generation, iPadOS 27.2.1) since 2026-12-10: version 0.1 (1) from `main`, installed with `xcrun devicectl device install app` and opened, with no demo arguments because the iPad is on the user's iCloud. The Mac confirmed the app's process was running, and the user reported that it opened showing their own people, so the new build reads their iCloud data on a real device. Nothing else on the iPad has been reported yet: the layout, a change made there reaching another device, widgets, reminders. The signed build (`xcodebuild -scheme KeepInTouch -destination "platform=iOS,id=<device>" -allowProvisioningUpdates -allowProvisioningDeviceRegistration`) registered the iPad, the app group and the widget and Watch app IDs with the developer account. A development build like this stops opening when its signing profile expires and has to be installed again — waiting on: the user (say how it looks and feels)
- [ ] Stage 7 choices not on the boards: after "I got in touch" the Watch shows the next reminder with Undo (the board drew this only for Later); the screen goes back to the list after 5 seconds; someone on the list for a birthday shows "Birthday tomorrow" in place of the time; the title "Today" sits under the clock on the right, where watchOS puts it — waiting on: the user
- [ ] Have a native speaker read each of the nine translations, starting from `appstore/TRANSLATION-NOTES.md`. The biggest single choice in each is the wording of "I got in touch" — waiting on: the user (to find readers, or decide to launch some languages unread)
- [ ] The list of ten languages was Claude's proposal on 2026-12-07 and never confirmed one by one: English, German, Spanish, French, Italian, Brazilian Portuguese, Japanese, Korean, Simplified Chinese, Hindi — waiting on: the user
- [ ] Look at the final icon (`design/been-a-while-icon.png`) and say if it is right — waiting on: the user
- [ ] One wording changed for translation: under "How often" on Edit, the note that read "Close friends come up every 2 months." is now "Close friends · Every 2 months" — waiting on: the user
- [ ] Privacy policy and support pages: App Store Connect needs both addresses. Not written; they were meant to live at the web app's address, which waits on the decision below
- [ ] Listen to the app with VoiceOver on a real iPhone; the audit can't do that — waiting on: the user, or a tester
- [ ] Deploy the CloudKit schema to production before TestFlight — waiting on: the user (CloudKit console)
- [ ] Scrap the web app as decided: tag the last web version, remove its code from `main`, keep the address for privacy and support pages — waiting on: the user's go-ahead, because it changes the live site
- [ ] `docs/ios-plan.md` describes the November build and is out of date
- [ ] The design preview video (`design/been-a-while-preview.mp4`) shows pre-review wording

## Gotchas

- **Minimum is iOS 26 and macOS 26** (raised from 18 and 15 on 2026-12-09, following "latest two versions"). The app uses `navigationSubtitle` and the system glass tab bar.
- **Search in a sheet moves to the bottom** on iOS 26 and later, whatever placement is asked for. The chooser uses its own `SearchField` at the top so search is always in view.
- **Form row colours** need `listRowBackground` on a `Group` around the sections; on the `Form` itself it does nothing.
- **A fresh simulator launch can leave the app behind the Home Screen**; launch it a second time.
- **The data file moved (iPhone and iPad).** It now lives in the app group, at `Library/Application Support/default.store` inside it, so the widgets can read it. On first launch `Storage` copies an older file across with the database's own copy and leaves the original where it was. Never give `ModelConfiguration` no URL on iOS: with an app group, SwiftData would quietly open a new empty file there. The Mac has no app group and keeps SwiftData's own location.
- **A widget must never create the data file**, or the app would skip the move. `Storage.shared` returns nil in the widgets until the file exists.
- **Where a widget's circle runs.** On iOS 27 the two intents in `WidgetActions.swift` ask to run in the app (`allowedExecutionTargets`), which also rebuilds reminders and syncs. On iOS 26 they run inside the widget and save to the same file without sync; the app picks it up next time it opens, and the next day's reminder can be out of date until then. That path is untested.
- **Updates to a screen under another screen are held back.** A `.onChange` on the root list of a `NavigationStack` doesn't fire while a person's screen covers it. Requests from `Router` are handled on the stack itself.
- **One set of screens, two layouts.** Don't write a second Today or People for iPad. A screen checks `shownPerson` (nil on iPhone), opens people through `PersonLink`, and leaves a person's screen through `PersonView.close()`. A removed person must be taken off show before the delete, or the screen is drawn for someone who is gone.
- **The system's big title is unreliable in the middle column** on iPad (small on the first list at launch, big afterwards). `ColumnTitle` draws the title as the list's first row and the system's is removed there.
- **Sheets opened while the simulator's keyboard is hidden with a field still in focus** are laid out as if the keyboard were up. Relaunch before judging a sheet.
- **`APP_BUNDLE_ID`, not `PRODUCT_BUNDLE_IDENTIFIER`, in `Local.xcconfig`** since stage 5 (renamed there on 2026-12-09). The widget's ID is `<id>.widgets`, the group `group.<id>`.
- **The Watch holds no database and no iCloud.** It keeps the iPhone's last copy (`WatchSnapshot`) and its own unconfirmed taps (`WatchAction`) in its app group's settings. The iPhone names the taps it has saved in every copy it sends; until a tap is named, the Watch lays it over whatever copy it holds, so an older copy can't bring a person back. A tap that arrives twice is saved once. Change these rules only in `WatchSync` (core package), with a test.
- **A person's `key` is not the same text twice.** It is JSON, and JSON's parts come out in a different order from one call to the next. It is fine for finding the person again, and useless for comparing or hashing. The Watch's short name for a person (`WatchLink.watchID`) is made from the same identifier written with sorted keys. This cost an hour on 2026-12-10: taps from the Watch arrived and matched no one.
- **Watch buttons under a just-pushed screen swallow a tap** for a moment in the simulator; take a screenshot before deciding a tap did nothing.
- **The catalog writes English out too.** Every entry in `Localizable.xcstrings` has an English value equal to its key. Without them the built app has no English folder, and someone whose iPhone is in English with German second would be shown German.
- **Text that isn't translated gives no warning.** A literal handed to a `String` parameter (`LabeledContent("…", value: "Up to \(n)")`, `Text(message ?? "…")`) compiles and shows English in every language. Use `Text("…")` or `String(localized:)`. Three of these were found on 2026-12-10 by listing every string literal in the code against the keys the compiler extracted.
- **The accessibility audit reads the screen as a picture.** It fails contrast on a list that is still fading in, and on rows seen through the glass tab bar; the test waits for each screen to settle and files those under "to look at". Its "text clipped" notes are raised for rows that are whole.
- **Running the UI tests shuts the simulator down afterwards** (iPhone 16 Pro Max here); boot it again before using it.
- **Developer Mode on an iPhone or iPad isn't on until it is confirmed after the restart.** Turning the switch on only restarts the device; an alert then asks "Turn On Developer Mode?" and wants the passcode. Until then `xcrun devicectl device info details` reports `developerModeStatus: disabled` and builds for the device time out. Check that value before building.
- **`npm test` can't start its browser on this Mac** until `npx playwright install` is run (a download): the installed Playwright package wants a browser build that isn't in `~/Library/Caches/ms-playwright`. On 2026-12-10 the tests were run, and passed, by preloading a three-line script that makes `chromium.launch` use the build that is there (`NODE_OPTIONS="--require <script>" npm test`). The same `executablePath` trick draws the icon and the boards. `ffmpeg` here has no text drawing.
- **Models stay CloudKit-ready**: every property has a default, relationships are optional, no unique constraints.
- **Today's list is worked out from dates, not stored**: people you were in touch with today, or moved to Later today, use up places. `DailyList.build` in the core package is the one place for that rule.
- Web app gotchas (service worker shell under `./`, bumping `APP_VERSION` and `VERSION` together, per-browser storage) are in `CLAUDE.md` and git history.

## People and access

One developer, the user. Team ID and bundle ID live in `ios/Local.xcconfig` (gitignored). The iCloud container is `iCloud.<bundle ID>`. Repository: https://github.com/iamarunr/keep-in-touch.

# Keep in Touch: notes for Claude Code

Read `HANDOFF.md` for history, architecture, data model, gotchas and open items.

**Direction (2026-11-09):** the project is moving to a native iOS app in `ios/`; see `docs/ios-plan.md`. The web app stays live but is frozen unless asked. The "Ground rules" below apply to the web app.

## Ground rules for this repo

- **Plain stack:** vanilla HTML/CSS/JS, no framework, no build step, no runtime dependencies. Keep it that way unless asked.
- **Storage:** everything is on-device via `store.js` (IndexedDB). Don't add a server or third-party service without asking.
- **Every release:** bump `APP_VERSION` in `index.html` **and** `VERSION` in `sw.js` together. That's how installed copies pick up the update and how the user confirms which build is running.
- **Tests:** run `npm test` before pushing (it starts `tests/serve.py`, which mimics Cloudflare Pages' `/index.html` → `/` redirect). Add a Playwright test for any bug fixed from real-device feedback.
- **Deploy:** push to `main`, and Cloudflare Pages auto-deploys to https://keep-in-touch-d58.pages.dev/
- **Shell vs. page:** the service worker serves the shell for navigations under the key `./`, never `./index.html`. A redirected response can't answer a navigation.
- **DOM:** build it with the `h()` helper (it sets text with textContent). Don't use `innerHTML` with user data.

## iOS app (`ios/`)

- **Name:** the app is called **Been a While** on the Home Screen and in its own messages. The folder, Xcode project, Swift package and bundle ID keep the KeepInTouch name. The web app is still Keep in Touch.
- **Stack:** SwiftUI + SwiftData, iOS 26+ and macOS 26+, no third-party dependencies. Logic with no UI lives in the `KeepInTouchCore` Swift package.
- **Tests:** `cd ios/KeepInTouchCore && swift test` (runs on the Mac, no simulator). Add a test for any rule you change in the package.
- **Project file:** `KeepInTouch.xcodeproj` uses folder-synced groups, so new files need no project edits. Three folders for the iPhone, iPad and Mac app: `ios/KeepInTouch/` (the app), `ios/Widgets/` (the widget extension, iPhone and iPad only), `ios/Common/` (compiled into both: models, storage, theme, the daily list, the string catalog).
- **Watch:** three more folders, also folder-synced: `ios/Watch/` (the Watch app, watchOS 26+), `ios/WatchFace/` (its widgets for the watch face), `ios/WatchCommon/` (compiled into both). The Watch keeps no database and never talks to iCloud: the iPhone sends it a small copy of who could come up soon, and saves what is done on the Watch (`KeepInTouch/WatchLink.swift`). The rules for both sides are `WatchSync` in the package; change them there, with a test. The Watch targets compile `Common/` too, minus the files that need the database, so keep `Person` out of `Theme.swift` and `PlatformCommon.swift`.
- **Ten languages:** every text the app shows is in `ios/Common/Localizable.xcstrings`. Write new text as a whole phrase with `Text("…")` or `String(localized:)`, never built from pieces and never with a person's or a group's name inside a sentence; a `String` variable handed to `Text` is not translated. The rules package holds no wording. After adding text, add its nine translations to the catalog (they follow `appstore/TRANSLATION-BRIEF.md`) and mark them "needs review".
- **Accessibility:** `ios/UITests/` runs Apple's audit over the main screens at the usual and the largest text size; run it after changing a screen. Small text above and below rows uses `.sectionNote()` or `Section(heading:)`, because the system's grey is too faint on the paper background.
- **One app target, two platforms:** the app also builds for macOS (`-destination platform=macOS`). Put iPhone/Mac differences in `Platform.swift`, or in `Common/PlatformCommon.swift` when the widgets need them too, not in the screens. Never launch the Mac build with `-seedDemo`: it's signed in to iCloud, so demo people would sync into real data.
- **One set of screens, two layouts:** iPhone has tabs; iPad and Mac have sidebar, list and person side by side (`WideView.swift`). The same Today, People and Person screens serve both and check the `shownPerson` environment value (nil on iPhone). Don't fork a screen per device.
- **Shared data:** on iPhone and iPad the data file lives in the app group so the widgets can read it (`Common/Store.swift`). Only the app creates or syncs it; a widget must never create it. The widgets read a copy of the settings they need, which the app writes with `Keys.copyToWidgets()`.
- **iCloud sync is on** (`ios/KeepInTouch/Sync.swift`). The simulator isn't signed in to iCloud, so it always runs local-only and can't test sync.
- **Models stay CloudKit-ready:** every property has a default, relationships are optional, no unique constraints.
- **Personal values** (team ID, and the bundle ID as `APP_BUNDLE_ID`) go in `ios/Local.xcconfig`, which is gitignored. Never put them in the project file. The widget's bundle ID, the app group and the iCloud container are all named from `APP_BUNDLE_ID`.
- **Dates** are `YYYY-MM-DD` strings via `Day`, the same as the web app's backup format.

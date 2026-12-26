# iOS app

Native SwiftUI app «Книжный квест» in `ios/` (spec `.scratch/specs/003-ios-foundation-home.md`).

## Requirements

Xcode 15.4 (iOS 17.5 simulator runtime), and from Homebrew: `brew install xcodegen swiftlint swiftformat`.
The linters are pinned in CI to SwiftFormat 0.54.3 and SwiftLint 0.55.1; newer versions add rules, so keep
local versions the same (or update the pin in `.github/workflows/ios.yml` together with the code).
The Xcode project is generated from `ios/project.yml` and is not committed.

```sh
cd ios
make check        # SwiftFormat --lint, SwiftLint --strict, unit and UI tests on the "iPhone 15" simulator
make integration  # the HTTP client against a real server/ on this Mac (Node 22.18+, database in memory)
make run          # build, install and launch in the simulator
make screenshots  # UI tests that save screens to ios/build/screenshots, for comparing with the boards
make format       # fix formatting and autocorrectable lint issues
```

`make` creates the "iPhone 15" simulator if it is missing (a fresh Mac has only the runtime). Another device:
`make test SIMULATOR="iPhone 15 Pro"`.

## Layout

- `ReadingQuest/App` — entry point, shell, tab bar, `AppDependencies` (API and "today" from launch arguments).
- `ReadingQuest/Core/API` — the contract; `ReadingQuest/Core/Mock` — the mock server and game rules.
- `ReadingQuest/Features/<Feature>` — screens and their state.
- `ReadingQuest/DesignSystem` — colour tokens (`Palette`), fonts (`Typography`: Unbounded, Inter, Dynamic Type),
  `glass` modifier, `OrbBackground`, `QuestIconView`.
- `ReadingQuest/Resources` — fonts (OFL licences next to them), `Assets.xcassets/Icons`.
- `ReadingQuestTests` (XCTest unit tests), `ReadingQuestUITests` (XCUITest).

## Icons

Every icon is a static SVG image set: `<name>-sm` with fine details left out and `<name>-lg` for 32 pt and up
(plus `level-shield`, the shield without a number, and `star-filled`). `QuestIconView(icon:size:muted:)` picks the
set by size; `muted` greys the clay out, as for an inactive tab. A new icon: add both SVGs (24×24 viewBox,
"Preserve Vector Data" on) and a case in `QuestIcon`; `DesignSystemTests` checks every case has both sets.

## Screenshots

`saveScreenshot("name")` in a UI test writes `$RQ_SCREENSHOTS/name.png` when the variable is set
(`make screenshots` sets it). For the running app: `xcrun simctl io booted screenshot home.png`.

## Mock server

`Core/Mock` is the fake backend: the game rules (`docs/game-rules.md`), the scenarios and the server, behind
`QuestAPI` (`Core/API`, `docs/api.md`). Screens get it from `@Environment(\.dependencies)` and never compute rules
themselves.

Launch arguments (`-failTimes 1`: fail once, then answer — a retry that works; `-failAfter 1`: load fine, then
fail — a pull-to-refresh that fails):

| Argument    | Values                                                            | Default       |
| ----------- | ----------------------------------------------------------------- | ------------- |
| `-scenario` | `demo`, `empty`, `newbie`, `streak-lost`, `quests-done`, `legend` | `demo`        |
| `-latency`  | ms per call                                                       | `450`         |
| `-fail`     | comma list of operations, or `all`                                | none          |
| `-failWith` | `network`, `unavailable`, `server`, `unauthorized`                | `unavailable` |
| `-failTimes`| only the first N calls of the `-fail` operations break            | all break     |
| `-failAfter`| the first N calls of the `-fail` operations go through            | `0`           |
| `-persist`  | `0` keeps changes in memory only                                  | on            |
| `-now`      | `YYYY-MM-DD`, a fixed "today" for tests and screenshots           | real date     |

`make run ARGS="-scenario empty -latency 1500"`; in UI tests `app.launchArguments = [...]`. With `persist` each
scenario's shelf is a JSON file in Application Support/MockServer of the app's container.

Scenarios: `demo` (9 books, a 9-week streak), `empty`, `newbie` (one book), `streak-lost`, `quests-done`
(every weekly quest done), `legend` (every achievement, a legendary author).

## Account

Without an account the app runs on the mock above (books on the phone). Главная → the account button → «Аккаунт»
signs in to a real server (`docs/server.md`): `App/Account.swift` keeps the session in the Keychain and swaps the
API, which rebuilds every tab. `unauthorized` from the server signs out and reopens the sheet.

For UI tests and demos, `-account mock` signs in without a server (the session is in memory):

| Argument          | Values                                                                          |
| ----------------- | ------------------------------------------------------------------------------- |
| `-account`        | `mock`: anyone gets in; the name «занято» is taken, the password `00000000` is wrong |
| `-session`        | a name: start signed in                                                         |
| `-accountScenario`| the signed-in reader's shelf, a scenario name (`newbie`)                        |
| `-accountFail`    | `unauthorized` (or `network`, …): every call of the signed-in shelf fails       |

UI tests type digits into the password field: the simulator's secure field drops typed letters.

## Reference summaries

`ReadingQuestTests/Fixtures/summary-*.json` are the summaries of every scenario on 16 December 2026 (and of
`demo` on Sunday 20 and Monday 21 December), taken from the original rules implementation (the web mock, removed
from the repository; see git history before the iOS-only commit). `MockSummaryParityTests` requires the server to
return exactly these. When a rule or a scenario changes on purpose, update the fixture in the same change and say
why.

## On the phone via SideStore

No Apple Developer account is needed: every push to `main` that passes iOS CI is built by
`.github/workflows/release.yml` into an unsigned `ReadingQuest.ipa` (GitHub release `build-<n>`, version
`0.1.<n>`), and `source.json` in the permanent `sidestore` release is updated. SideStore signs the app on the phone
with a free Apple ID. Locally: `make ipa BUILD=<n>` → `ios/build/ipa/ReadingQuest.ipa`.

Source URL: `https://github.com/ssxdtxr/my-self/releases/download/sidestore/source.json`

Once, with the Mac (instructions: https://docs.sidestore.io):

1. Install SideStore on the iPhone and sign in with your Apple ID; it needs a pairing file made on the Mac.
2. On the iPhone: Settings → Privacy & Security → Developer Mode → on (restart).
3. In SideStore: Sources → + → the source URL above → «Книжный квест» → Install.

After that: a new build appears in SideStore about 15–20 minutes after the push (CI + release); tap «Update».
Data stays: the bundle id does not change, so the mock's books in Application Support survive updates.

Limits of a free Apple ID: the signature lasts 7 days — SideStore refreshes it itself (open it at least once a
week; if the app stopped opening, open SideStore → My Apps → Refresh); at most 3 sideloaded apps at a time.
An older build: install it from the list of versions in SideStore or from the GitHub release (the 10 newest are kept).

The app icon is `Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (1024×1024, opaque; the clay «shelf»
icon on the orb background).

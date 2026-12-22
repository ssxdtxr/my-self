# iOS app

Native SwiftUI version of «Книжный квест» in `ios/` (spec `.scratch/specs/003-ios-foundation-home.md`).
The web app in `src/` stays as the behaviour reference.

## Requirements

Xcode 15.4 (iOS 17.5 simulator runtime), and from Homebrew: `brew install xcodegen swiftlint swiftformat`.
The Xcode project is generated from `ios/project.yml` and is not committed.

```sh
cd ios
make check        # SwiftFormat --lint, SwiftLint --strict, unit and UI tests on the "iPhone 15" simulator
make run          # build, install and launch in the simulator
make screenshots  # UI tests that save screens to ios/build/screenshots, for comparing with the boards
make format       # fix formatting and autocorrectable lint issues
make icons        # re-export icons from src/shared/ui/quest-icons (needs npm install in the repo root)
make fixtures     # re-export the web mock's summaries that the Swift mock must match
```

`make` creates the "iPhone 15" simulator if it is missing (a fresh Mac has only the runtime). Another device:
`make test SIMULATOR="iPhone 15 Pro"`.

## Layout

- `ReadingQuest/App` — entry point, shell, tab bar, `AppDependencies` (API and "today" from launch arguments).
- `ReadingQuest/Core/API` — the contract; `ReadingQuest/Core/Mock` — the mock server and game rules.
- `ReadingQuest/Features/<Feature>` — screens and their state.
- `ReadingQuest/DesignSystem` — colour tokens (`Palette`), fonts (`Typography`: Unbounded, Inter, Dynamic Type),
  `glass` modifier, `OrbBackground`, `QuestIconView`.
- `ReadingQuest/Resources` — fonts (OFL licences next to them), `Assets.xcassets/Icons` (generated, do not edit).
- `ReadingQuestTests` (XCTest unit tests), `ReadingQuestUITests` (XCUITest).

## Icons

`make icons` renders every icon of `src/shared/ui/quest-icons` to a static SVG image set: `<name>-sm` with the
small-size details hidden and `<name>-lg` for 32 pt and up. `QuestIconView(icon:size:muted:)` picks the set by
size; `muted` greys out an inactive tab like `is-muted` on the web. Icon motion is not ported.

## Screenshots

`saveScreenshot("name")` in a UI test writes `$RQ_SCREENSHOTS/name.png` when the variable is set
(`make screenshots` sets it). For the running app: `xcrun simctl io booted screenshot home.png`.

## Mock server

`Core/Mock` is a Swift port of the web mock (`src/shared/api/mock`): the game rules, the scenarios and the
server, behind `QuestAPI` (`Core/API`, mirroring `contracts.ts`). Screens get it from
`@Environment(\.dependencies)` and never compute rules themselves.

Launch arguments, the same as the web URL parameters (`docs/api.md`):

| Argument    | Values                                                            | Default       |
| ----------- | ----------------------------------------------------------------- | ------------- |
| `-scenario` | `demo`, `empty`, `newbie`, `streak-lost`, `quests-done`, `legend` | `demo`        |
| `-latency`  | ms per call                                                       | `450`         |
| `-fail`     | comma list of operations, or `all`                                | none          |
| `-failWith` | `network`, `unavailable`, `server`                                | `unavailable` |
| `-persist`  | `0` keeps changes in memory only                                  | on            |
| `-now`      | `YYYY-MM-DD`, a fixed "today" for tests and screenshots           | real date     |

`make run ARGS="-scenario empty -latency 1500"`; in UI tests `app.launchArguments = [...]`. With `persist` each
scenario's shelf is a JSON file in Application Support/MockServer of the app's container.

Parity with the web: `make fixtures` runs the web mock on 16 December 2026 (and a Sunday and a Monday) and saves
every scenario's summary to `ReadingQuestTests/Fixtures`; `MockSummaryParityTests` requires the Swift server to
return exactly the same. Re-export after changing the web rules or scenarios.

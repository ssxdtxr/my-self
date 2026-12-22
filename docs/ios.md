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
```

`make` creates the "iPhone 15" simulator if it is missing (a fresh Mac has only the runtime). Another device:
`make test SIMULATOR="iPhone 15 Pro"`.

## Layout

- `ReadingQuest/App` — entry point, shell, tab bar.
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

## Mock server arguments

Arrive with ticket 010 (`-scenario`, `-latency`, `-fail`, `-failWith`, `-persist`, `-now`), e.g.
`make run ARGS="-scenario empty"`.

# Книжный квест — instructions for agents

A gamified reading log for iPhone: the reader records finished books and authors, earns XP, levels, weekly quests,
a weekly streak, author rarity and achievements. Native SwiftUI app in `ios/`, light "liquid glass" look.
The design source of truth is the canvas artifact (see `docs/design.md`). The backend does not exist yet: the app
runs against an in-app mock server that implements the API contract (`docs/api.md`).

Reply to the user in Russian. Code, comments and commit messages are in English; UI copy is in Russian.

## Commands

```sh
cd ios
make check        # SwiftFormat --lint + SwiftLint --strict + unit and UI tests — must pass before you say "done"
make run          # build and launch in the simulator; mock arguments: make run ARGS="-scenario empty"
make screenshots  # UI tests save every state's screenshot to ios/build/screenshots
make format       # fix formatting
```

Xcode 15.4, XcodeGen, SwiftLint 0.55.1, SwiftFormat 0.54.3 (`docs/ios.md`). The Xcode project is generated from
`ios/project.yml`; never commit `ReadingQuest.xcodeproj`.

## Stack

SwiftUI, iOS 17+, iPhone, portrait, light theme. Swift 5.10 with strict concurrency (`complete`), Observation
(`@Observable`), XCTest and XCUITest. No third-party packages.

## Architecture

- `App/` — entry point, shell, tab bar, `AppDependencies` (API and "today" from launch arguments).
- `Features/<Feature>/` — a screen: `…Model` (`@Observable`, loads data), `…Content` (texts and VoiceOver phrases
  built from API data, unit-tested), views that only draw.
- `Core/API` — the contract (`QuestAPI`, models, `APIError`); `Core/Mock` — the mock server and game rules;
  `Core/Format` — Russian numbers, plurals, dates.
- `DesignSystem/` — tokens, fonts, glass, background, icons, shared views.

Game rules (XP, quests, streak, rarity, achievements) belong to the server. They live in `Core/Mock/Rules.swift`;
UI code never recomputes them — it shows what the API returns.

## Rules

- Every screen handles loading, empty, error (with retry) and success, and disabled states where they apply.
  Mutations show progress and keep user input on failure. Look at the canvas boards for each state.
- Change the API only through the `api-contract` skill: `Core/API`, the mock, `docs/api.md`, tests together.
- No force unwraps (`!`), no `try!`, no force casts; handle errors with `APIError`. Never call `Date()` in rules
  or content: "today" comes from `AppDependencies.now`.
- Accessibility: every control has a VoiceOver label; cards read as one phrase; headings have `.isHeader`;
  decorative images are hidden; Dynamic Type up to accessibility sizes without clipping; respect Reduce Motion.
- Do not edit `.github/` without being asked. Commit only when the user asks. Never push, force-push, or rewrite
  history on your own.

## Workflow

Spec → tickets → test-first implementation → review → user check. Details: `docs/agents/workflow.md`.
Specs and tickets live in `.scratch/` (`docs/agents/issue-tracker.md`). Claude Code helpers (subagents, hooks,
skills) are described in `docs/agents/harness.md`.

## Done means

`make check` passes, every state the screen can enter was screenshotted in the simulator (UI tests with mock
launch arguments, `make screenshots`) and compared with its board, and the report says what was and was not
verified.

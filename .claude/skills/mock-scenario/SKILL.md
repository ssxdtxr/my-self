---
name: mock-scenario
description: Add a mock data scenario or failure mode so a UI state can be reached by a launch argument. Use when a state from the canvas cannot be reproduced with the existing scenarios.
---

# Add a mock scenario

1. Add the case with its raw value and Russian `label` to `Scenario` in `ios/ReadingQuest/Core/Mock/Scenarios.swift`.
2. Add its rows in `rows`; dates are `daysAgo` relative to "now", so streaks stay alive whatever today is.
3. Add a test that proves the scenario shows the intended state (e.g. streak 0, all medals), and a reference
   summary in `ReadingQuestTests/Fixtures/summary-<scenario>.json` if the parity test should cover it.
4. Add it to the scenarios list in `docs/ios.md` and to the state table in the `verify-ui` skill if it is a new
   state to check.

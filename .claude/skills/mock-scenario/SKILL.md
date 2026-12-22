---
name: mock-scenario
description: Add a mock data scenario or failure mode so a UI state can be reached by URL. Use when a state from the canvas cannot be reproduced with the existing scenarios.
---

# Add a mock scenario

1. Add the id to `SCENARIOS` and a Russian label to `SCENARIO_LABELS` in `src/shared/api/mock/scenarios.ts`.
2. Add its rows in `rows()`; dates are `daysAgo` relative to "now", so streaks stay alive whatever today is.
3. Add a test in `server.test.ts` that proves the scenario shows the intended state (e.g. streak 0, all medals).
4. Add the row to the scenarios table in `docs/api.md` and to the state table in the `verify-ui` skill if it
   is a new state to check. The dev panel picks it up automatically.
5. iOS: the same rows in `ios/ReadingQuest/Core/Mock/Scenarios.swift`, then `make fixtures` in `ios/` and
   `make test` (the parity test covers every scenario).

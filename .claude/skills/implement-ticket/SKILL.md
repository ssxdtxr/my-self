---
name: implement-ticket
description: Implement one ticket from .scratch/tickets test-first (RED → GREEN → REFACTOR), verify it and hand it over. Use when the user says to implement / do a ticket or a screen that already has a ticket.
---

# Implement a ticket

1. Read the ticket, its spec, `AGENTS.md`, `docs/ios.md`. Set `Status: in-progress`. If anything is unclear, ask.
2. Missing API data → skill `api-contract` first. Missing state in the mock → skill `mock-scenario`.
3. **RED.** Write tests for each acceptance criterion: unit tests for the screen's `…Content` (texts, VoiceOver
   phrases) and `…Model` (with `testServer(scenario:fail:now:)`), XCUITest for what happens on screen (launch
   arguments `-scenario … -now 2026-12-16 -latency 0 -persist 0`, queries by accessibility label). Run them; they
   must fail for the intended reason (a missing type counts).
4. **GREEN.** Minimum code to pass. Icons through `QuestIconView`, colours and fonts from `DesignSystem`.
5. **REFACTOR** with tests green; keep views small; no game rules in UI.
6. `make check` must pass (run it in the background; UI tests take a minute).
7. Skill `verify-ui`: every state of the screen in the simulator vs the canvas board.
8. Subagent `code-reviewer` in a fresh context when the user asks for a review; fix what it finds.
9. Set `Status: review`, tick the criteria, add decisions to the ticket's Notes, and report: what changed, checks
   and results, what was not verified. The user moves it to `done`. Commit only if the user asks.

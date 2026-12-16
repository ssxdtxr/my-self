---
name: implement-ticket
description: Implement one ticket from .scratch/tickets test-first (RED → GREEN → REFACTOR), verify it and hand it over. Use when the user says to implement / do a ticket or a screen that already has a ticket.
---

# Implement a ticket

1. Read the ticket, its spec, `AGENTS.md`. Set `Status: in-progress`. If anything is unclear, ask before coding.
2. Decide where code goes (skill `fsd-placement`). Missing API data → skill `api-contract` first.
3. **RED.** Write tests for each acceptance criterion (subagent `test-writer` or yourself):
   `renderWithApi(<Page />, { api: testApi({ scenario, fail }) })`, queries by role/name. Run them; they must fail
   for the intended reason.
4. **GREEN.** Minimum code to pass (subagent `ui-builder` for UI). Icons from `@/shared/ui/quest-icons`.
5. **REFACTOR** with tests green; keep components focused; no game rules in UI.
6. `npm run check` must pass.
7. Skill `verify-ui`: every state of the screen in the browser vs the canvas board.
8. Subagent `code-reviewer` in a fresh context; fix what it finds.
9. Set `Status: review`, tick the criteria, and report: what changed, checks and results, what was not verified.
   The user moves it to `done`. Commit only if the user asks.

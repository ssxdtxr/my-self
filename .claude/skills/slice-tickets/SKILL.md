---
name: slice-tickets
description: Cut an approved spec into vertical, independently verifiable tickets in .scratch/tickets/. Use after a spec is ready, or when the user asks to break work into tasks.
---

# Slice a spec into tickets

- One ticket = one behaviour the user can see and check in the simulator, end to end (data → UI → states).
  Not "make components" or "add types".
- Order that usually works for a screen: contract/mock gaps → happy path → empty state → error + retry →
  loading → interactions → motion polish.
- Each ticket uses the template in `docs/agents/issue-tracker.md`: Given/When/Then criteria (with the mock launch
  arguments that reach the state), the canvas board, `Blocked by`. Numbers are global and never reused.
  Status `ready` when it has no open questions.
- Keep tickets small: a ticket that needs more than ~400 changed lines or several screens is two tickets.
- Report the list in order, one line each, with blockers. Next: skill `implement-ticket`.

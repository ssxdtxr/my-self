# Issue tracker

There is no external tracker. Specs and tickets are Markdown files in `.scratch/` (kept in git).

```
.scratch/
  specs/NNN-<slug>.md      one per feature or screen
  tickets/NNN-<slug>.md    one per vertical slice; NNN is global and never reused
```

Ticket template:

```md
# NNN: <behaviour in one line>

Status: draft | ready | in-progress | review | done | blocked
Spec: ../specs/NNN-<slug>.md
Blocked by: NNN, NNN (or "none")
Board: <canvas board name, e.g. "02 · Главная">

## Behaviour

What the user sees and does.

## Acceptance criteria

- [ ] Given … when … then …

## Notes

API calls, states, edge cases, decisions.
```

# Workflow

1. **Clarify.** Ask the user until behaviour, acceptance criteria and scope are clear. Grill one question at a
   time with a recommended answer. Look at the canvas boards for the screen (`docs/design.md`).
2. **Spec.** For anything bigger than one ticket, write `.scratch/specs/NNN-<slug>.md` (skill `write-spec`):
   problem, user-visible behaviour per state, API needs, out of scope, open questions.
3. **Slice.** Cut the spec into vertical tickets in `.scratch/tickets/` (skill `slice-tickets`). One ticket = one
   behaviour the user can check, with acceptance criteria and blockers. Typical order for a screen:
   contract/mock → happy path → empty → error/retry → loading → motion polish.
4. **Implement test-first** (skill `implement-ticket`): RED — a test through the public interface fails for the
   intended reason; GREEN — the minimum to pass; REFACTOR with tests green. UI tests use `renderWithApi()`.
5. **Verify** (skill `verify-ui`): `npm run check`; open the screen in the browser in every state
   (`?scenario=…&fail=…&latency=…`); compare with the canvas board. iOS (`ios/`, `docs/ios.md`): `make check`,
   then `make screenshots` and compare every state's screenshot with the board.
6. **Review** in a fresh context (subagent `code-reviewer`): project rules and conformance to the ticket.
7. **Hand over:** what changed, checks run and their result, what was not verified, next step.
   Commit only when the user asks.

Status of a ticket is its `Status:` line: `draft` → `ready` → `in-progress` → `review` → `done` (or `blocked`).

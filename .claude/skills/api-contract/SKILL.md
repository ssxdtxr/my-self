---
name: api-contract
description: Add or change an API operation or type of «Книжный квест» (contracts, mock server, docs, tests together). Use when a screen needs data or an action the QuestApi does not have.
---

# Change the API contract

Four places change together, in this order:

1. `src/shared/api/contracts.ts` — the types (and `types.ts` for a new `QuestApi` method + `OPERATIONS`).
   Shapes are what a backend would send: plain JSON, dates as `YYYY-MM-DD`, ids as strings.
2. `src/shared/api/mock/server.ts` — implement it via `call(op, options, run)` so latency, abort and failure
   injection work. Rules in `mock/engine/rules.ts` with tests in `rules.test.ts`.
3. `docs/api.md` — the table row and any new error case.
4. Tests in `src/shared/api/mock/server.test.ts`: happy path, validation/not_found, failure injection.

5. iOS (`ios/`, once the operation is used there): `Core/API` types and `QuestAPI`, `Core/Mock` rules and
   `MockQuestServer`, XCTest cases; `make fixtures` re-exports the web mock's answers that the Swift port must match.

Then `queryKeys` if it is a new read, `npm run check`, and tell the user in plain words what the contract now
promises — it is what the backend will have to implement.

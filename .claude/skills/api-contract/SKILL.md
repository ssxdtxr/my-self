---
name: api-contract
description: Add or change an API operation or type of «Книжный квест» (contract, mock server, docs, tests together). Use when a screen needs data or an action the QuestAPI does not have.
---

# Change the API contract

Four places change together, in this order:

1. `ios/ReadingQuest/Core/API` — models in `Contracts.swift` (`Codable`, `Sendable`, `Equatable`, JSON field names
   as a backend would send them: dates `YYYY-MM-DD`, ids strings), the method in `QuestAPI`, the case in
   `APIOperation`.
2. `ios/ReadingQuest/Core/Mock/MockQuestServer.swift` — implement it via `call(.operation) { … }` so latency and
   failure injection work. Rules in `Rules.swift`.
3. `docs/api.md` — the table row, the shape, any new error case.
4. XCTest: happy path, validation / not_found, failure injection (`MockServerTests` and friends).

Then `make check`, and tell the user in plain words what the contract now promises — it is what the backend will
have to implement.

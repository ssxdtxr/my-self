# Книжный квест — instructions for agents

A gamified reading log: the reader records finished books and authors, earns XP, levels, weekly quests,
a weekly streak, author rarity and achievements. Mobile-first web app, light "liquid glass" look.
The design source of truth is the canvas artifact (see `docs/design.md`). The backend does not exist yet:
the app runs against an in-browser mock server that implements the API contract.

Reply to the user in Russian. Code, comments and commit messages are in English; UI copy is in Russian.

## Commands

```sh
npm run dev          # http://127.0.0.1:5180 (mock API; dev panel bottom right); /icons.html — icon gallery
npm run check        # typecheck + eslint + steiger (FSD) + prettier --check + vitest — must pass before you say "done"
npm run test:watch   # TDD loop
npm run build
```

Use npm only. Node 22 (`.nvmrc`).

The native iOS app (SwiftUI) lives in `ios/`: `cd ios && make check`. How to build, run and screenshot it:
`docs/ios.md`. Same rules apply there: game rules belong to the (mock) server, every state is handled, UI copy
is Russian, VoiceOver labels and Reduce Motion are required.

## Stack

React 19, TypeScript strict (`noUncheckedIndexedAccess`), Vite 8, Tailwind CSS 4 (tokens in
`src/app/styles/global.css`), TanStack Query 5, Vitest + Testing Library (jsdom), Feature-Sliced Design.

## Architecture (FSD)

`src/app` → `pages` → `widgets` → `features` → `entities` → `shared`. A layer imports only from layers
below it, and another slice only through its public `index.ts`. ESLint and Steiger enforce both.

- `shared/api` — the API contract (`contracts.ts`), `QuestApi` interface, `useApi()`, query keys,
  and the mock server (`mock/`: scenarios, URL config, game rules engine).
- `shared/ui/quest-icons` — the animated clay icon set (26 icons; README inside). Use these, never draw new ones inline.
- `shared/lib/testing` — `renderWithApi()`, `testApi()`, `TEST_NOW`.
- `app/dev/MockPanel` — dev-only switch for scenario, latency and failing calls.

Game rules (XP, quests, streak, rarity, achievements) belong to the server. They live in
`shared/api/mock/engine/rules.ts`; UI code never recomputes them — it shows what the API returns.

## Rules

- Every screen handles loading, empty, error (with retry) and success, and disabled states where they apply.
  Mutations show progress and keep user input on failure. Look at the canvas boards for each state.
- Data goes through TanStack Query with `queryKeys`; pass the query's `signal` to the API. After a mutation that
  changes the shelf, invalidate `queryKeys.all`.
- Change the API only through the `api-contract` skill: `contracts.ts`, mock, `docs/api.md`, tests together.
- No `any`, no non-null `!`, no type assertions to hide a problem. Validate `unknown` before use.
- Semantic HTML first; every control has a label; everything works with the keyboard; respect
  `prefers-reduced-motion`. Glass cards never get `transform` on the element that measures itself.
- Secrets never go into the frontend or `VITE_*` variables.
- Do not edit `package-lock.json` by hand, `.env*`, or `.github/` without being asked.
- Commit only when the user asks. Never push, force-push, or rewrite history on your own.

## Workflow

Spec → tickets → test-first implementation → review → user check. Details: `docs/agents/workflow.md`.
Specs and tickets live in `.scratch/` (`docs/agents/issue-tracker.md`). Claude Code helpers (subagents, hooks,
skills) are described in `docs/agents/harness.md`.

## Done means

`npm run check` passes, the affected screen was opened in the browser in every state it can enter
(use `?scenario=` / `?fail=`), and the report says what was and was not verified.

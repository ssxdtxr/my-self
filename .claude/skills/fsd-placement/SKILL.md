---
name: fsd-placement
description: Decide where new code goes in the Feature-Sliced structure of «Книжный квест» and how it is imported. Use before creating a file in src/.
---

# Where code goes

| What                                                                                | Where                            |
| ----------------------------------------------------------------------------------- | -------------------------------- |
| A route/screen (home, shelf, authors, awards, welcome)                              | `pages/<screen>/ui` + `index.ts` |
| A big block reused on several screens (tab bar, level card shown on two pages)      | `widgets/<name>`                 |
| A user action with its own state (add book sheet, delete book, search)              | `features/<verb-noun>`           |
| A domain thing's display and its queries (book row, author card, achievement medal) | `entities/<noun>`                |
| API, contract, mock                                                                 | `shared/api`                     |
| Generic UI (EmptyState, Sheet, Skeleton, Button, glass Card), icons                 | `shared/ui/<name>`               |
| Helpers without domain meaning (formatting, plural, dates)                          | `shared/lib/<name>`              |
| App shell, providers, routing, global styles, dev panel                             | `app`                            |

Rules:

- Start in the page; extract to a lower layer only when a second user appears (no speculative slices).
- Segments inside a slice: `ui`, `model` (hooks, queries, state), `lib`, `api`. Each slice exports through `index.ts`.
- Import another slice only through its index (`@/entities/book`), and only from lower layers.
  `npm run lint` and `npm run lint:fsd` check this.
- For deeper questions use the global `feature-sliced-design` skill.

# API contract

Types: `src/shared/api/contracts.ts` (the source of truth). Implemented today by the in-browser mock
(`src/shared/api/mock`). A real backend must serve the same shapes under `/api`.

| Operation (`QuestApi`) | HTTP (proposed)           | Returns                                                                                                     |
| ---------------------- | ------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `getSummary`           | `GET /api/summary`        | `Summary` — level, XP, counters, streak, last 8 weeks, this week's quests, 3 newest books, quest reset date |
| `listBooks({ query })` | `GET /api/books?query=`   | `BookList` — newest first, `total` ignores the query                                                        |
| `previewBook(NewBook)` | `POST /api/books/preview` | `BookPreview` — XP the book would give, new author or not                                                   |
| `addBook(NewBook)`     | `POST /api/books`         | `AddBookResult` — saved book and its `Reward`                                                               |
| `deleteBook(id)`       | `DELETE /api/books/:id`   | nothing (204)                                                                                               |
| `listAuthors`          | `GET /api/authors`        | `AuthorCard[]` — most books first                                                                           |
| `listAchievements`     | `GET /api/achievements`   | `Achievement[]` — all 9, locked ones included                                                               |

Every `Book` carries `xp`: what it brought when it was added (the book, a new author, quests it completed). The
server stores it; a client never computes it. `NewBook` has neither `id` nor `xp`.

Errors reject with `ApiError { code, message }`; `code` is one of `network`, `unavailable`, `validation`,
`not_found`, `server`. `message` is Russian and may be shown to the user.

## Mock server

URL parameters (also set by the dev panel):

| Param      | Values                                                            | Default                        |
| ---------- | ----------------------------------------------------------------- | ------------------------------ |
| `scenario` | `demo`, `empty`, `newbie`, `streak-lost`, `quests-done`, `legend` | `demo`                         |
| `latency`  | ms per call                                                       | `450`                          |
| `fail`     | comma list of operations, or `all`                                | none                           |
| `failWith` | `network`, `unavailable`, `server`                                | `unavailable`                  |
| `persist`  | `0` keeps changes in memory only                                  | on (localStorage per scenario) |

Example: `/?scenario=empty&latency=1500` · `/?fail=addBook&failWith=network`.

The iOS app has a Swift port of the mock (`ios/ReadingQuest/Core/Mock`) configured by launch arguments with the
same names and values, plus `-now YYYY-MM-DD` (see `docs/ios.md`). Its answers are checked against fixtures exported
from this mock (`ios/scripts/export-mock-fixtures.mjs`).

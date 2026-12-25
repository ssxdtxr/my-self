# API contract

The app talks to its backend through `QuestAPI` (`ios/ReadingQuest/Core/API`). Two implementations: the in-app
mock server (`ios/ReadingQuest/Core/Mock`, without an account) and the HTTP client of the real server
(`server/`, `docs/server.md`), which serves the same JSON shapes under `/api`.
Dates are local `YYYY-MM-DD` strings, ids are strings, field names are as below.

| Operation          | HTTP           | Returns                                                                                                     | In Swift |
| ------------------ | ------------------------- | ----------------------------------------------------------------------------------------------------------- | -------- |
| `getSummary`       | `GET /api/summary`        | `Summary` — level, XP, counters, streak, last 8 weeks, this week's quests, 3 newest books, quest reset date | yes      |
| `loadExample`      | `POST /api/example`       | `Summary` — after replacing all the reader's books with the example shelf (9 books)                         | yes      |
| `listBooks(query)` | `GET /api/books?query=`   | `BookList` — newest first, `total` ignores the query                                                        | yes      |
| `previewBook`      | `POST /api/books/preview` | `BookPreview` — XP the book would give, new author or not                                                   | yes      |
| `addBook`          | `POST /api/books`         | `AddBookResult` — saved book and its `Reward`                                                               | yes      |
| `deleteBook(id)`   | `DELETE /api/books/:id`   | nothing (204)                                                                                               | yes      |
| `listAuthors`      | `GET /api/authors`        | `[AuthorCard]` — most books first, then by name                                                             | yes      |
| `listAchievements` | `GET /api/achievements`   | `[Achievement]` — all 9, locked ones included                                                               | yes      |

Every `Book` carries `xp`: what it brought when it was added (the book, a new author, quests it completed). The
server stores it; a client never computes it. `NewBook` has neither `id` nor `xp`.

`loadExample` backs «Посмотреть на примере»: the example books are ordinary saved books (ids `example-N`,
XP worked out as if added in reading order); the reader removes them by deleting.

Errors throw `APIError { code, message }`; `code` is one of `network`, `unavailable`, `validation`, `not_found`,
`server`, `unauthorized`. `message` is Russian and may be shown to the user. Over HTTP an error is the JSON body
`{ code, message }` with status 400 `validation`, 401 `unauthorized`, 404 `not_found`, 503 `unavailable`,
500 `server`; `network` is the client's own (no connection).

## Accounts and HTTP

Every operation above needs `Authorization: Bearer <token>`; without a valid one: 401 `unauthorized`
«Войди в аккаунт заново». The client sends `X-Local-Date: YYYY-MM-DD`, the reader's today: the server trusts it
within a day of its own UTC date (weeks, quests and «Дата не может быть в будущем» follow the reader's day).

| Operation  | HTTP                      | Body / returns                                                                       |
| ---------- | ------------------------- | ------------------------------------------------------------------------------------ |
| `health`   | `GET /api/health`         | `{ ok: true }`, no token                                                             |
| `register` | `POST /api/auth/register` | `{ name, password }` → 201 `{ token, name }`                                         |
| `login`    | `POST /api/auth/login`    | `{ name, password }` → `{ token, name }` (the name as registered)                    |
| `logout`   | `POST /api/auth/logout`   | 204, the token stops working                                                         |
| `me`       | `GET /api/auth/me`        | `{ name }`                                                                           |

Names are 3–32 letters, digits, `_` and `-`, unique whatever the case. Errors: `validation` «Имя: от 3 до 32
символов — буквы, цифры, _ и -» · «Пароль: не короче 8 символов» · «Это имя уже занято»; `unauthorized` «Неверное
имя или пароль»; after five failures in a row `unavailable` «Слишком много попыток. Подожди минуту».

## Shapes

All of them are in Swift (`Core/API/Contracts.swift`):

```
Genre        "Фантастика" | "Классика" | "Роман" | "Детектив" | "Нон-фикшн" | "Поэзия"
NewBook      { title, author, pages: Int, genre: Genre, rating: Int 1–5, finishedAt: "YYYY-MM-DD" }
BookPreview  { xp: Int, newAuthor: Bool }
Reward       { xp: Int, levelUp: { level: Int, title: String } | null, newAuthor: Bool, unlocked: [String] }
AddBookResult{ book: Book, reward: Reward }
BookList     { items: [Book], total: Int }
Rarity       { name, tone: "common" | "rare" | "epic" | "legendary", toNext: Int, nextName: String | null,
               progress: Double 0–1 }
AuthorCard   { key, name, count: Int, rarity: Rarity }
Achievement  { id: "first" | "worm" | "collector" | "loyal" | "marathon" | "omnivore" | "heavy" | "streak" | "legend",
               name, description, current: Int, goal: Int, unlocked: Bool }
```

`addBook` validates on the server, in this order, with `validation` errors: «Укажи название книги» · «Укажи автора»
· «Страниц: от 1 до 10 000» · «Неизвестный жанр» · «Оценка: от 1 до 5» · «Дата в формате ГГГГ-ММ-ДД» ·
«Дата не может быть в будущем». In Swift `Genre` is an enum, so «Неизвестный жанр» comes only from a backend
that gets raw JSON. Title and author are trimmed, inner spaces of the author collapsed.
`deleteBook` of an unknown id: `not_found`, «Книга уже удалена». `listBooks` matches the query in title or author,
case-insensitive.

## Mock server

Configured by launch arguments, see `docs/ios.md`: `-scenario`, `-latency`, `-fail`, `-failWith`, `-persist`,
`-now`. Failure texts: `network` «Нет соединения с сервером», `unavailable` «Сервер временно недоступен»,
`server` «Ошибка на сервере».

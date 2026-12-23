# API contract

The app talks to its backend through `QuestAPI` (`ios/ReadingQuest/Core/API`). Today it is implemented by the
in-app mock server (`ios/ReadingQuest/Core/Mock`); a real backend must serve the same JSON shapes under `/api`.
Dates are local `YYYY-MM-DD` strings, ids are strings, field names are as below.

| Operation          | HTTP (proposed)           | Returns                                                                                                     | In Swift |
| ------------------ | ------------------------- | ----------------------------------------------------------------------------------------------------------- | -------- |
| `getSummary`       | `GET /api/summary`        | `Summary` — level, XP, counters, streak, last 8 weeks, this week's quests, 3 newest books, quest reset date | yes      |
| `loadExample`      | `POST /api/example`       | `Summary` — after replacing all the reader's books with the example shelf (9 books)                         | yes      |
| `listBooks(query)` | `GET /api/books?query=`   | `BookList` — newest first, `total` ignores the query                                                        | 011      |
| `previewBook`      | `POST /api/books/preview` | `BookPreview` — XP the book would give, new author or not                                                   | 011      |
| `addBook`          | `POST /api/books`         | `AddBookResult` — saved book and its `Reward`                                                               | 011      |
| `deleteBook(id)`   | `DELETE /api/books/:id`   | nothing (204)                                                                                               | 011      |
| `listAuthors`      | `GET /api/authors`        | `[AuthorCard]` — most books first, then by name                                                             | 011      |
| `listAchievements` | `GET /api/achievements`   | `[Achievement]` — all 9, locked ones included                                                               | 011      |

Every `Book` carries `xp`: what it brought when it was added (the book, a new author, quests it completed). The
server stores it; a client never computes it. `NewBook` has neither `id` nor `xp`.

`loadExample` backs «Посмотреть на примере»: the example books are ordinary saved books (ids `example-N`,
XP worked out as if added in reading order); the reader removes them by deleting.

Errors throw `APIError { code, message }`; `code` is one of `network`, `unavailable`, `validation`, `not_found`,
`server`. `message` is Russian and may be shown to the user.

## Shapes

Implemented in Swift: `Book`, `Genre`, `Quest`, `WeekMark`, `Summary` (`Core/API/Contracts.swift`). The rest, to
add with ticket 011:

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
«Дата не может быть в будущем». Title and author are trimmed, inner spaces of the author collapsed.
`deleteBook` of an unknown id: `not_found`, «Книга уже удалена». `listBooks` matches the query in title or author,
case-insensitive.

## Mock server

Configured by launch arguments, see `docs/ios.md`: `-scenario`, `-latency`, `-fail`, `-failWith`, `-persist`,
`-now`. Failure texts: `network` «Нет соединения с сервером», `unavailable` «Сервер временно недоступен»,
`server` «Ошибка на сервере».

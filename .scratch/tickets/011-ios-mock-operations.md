# 011: Фейковый сервер на Swift: книги, авторы и достижения

Status: review
Spec: ../specs/003-ios-foundation-home.md
Blocked by: 010
Board: нет (данные для следующих экранов)

## Behaviour

Остальные операции `QuestAPI` по правилам веб-мока: `previewBook`, `addBook`, `listBooks(query:)`,
`deleteBook`, `listAuthors`, `listAchievements`.

## Acceptance criteria

- [x] Given случаи из `server.test.ts` и тестов правил веб-мока when те же вызовы в XCTest then те же результаты.
- [x] Given книга нового автора when `addBook()` then `reward.xp == book.xp` и включает бонус +40, `reward.newAuthor == true`.
- [x] Given книга, пересекающая порог уровня when `addBook()` then `reward.levelUp` с новым уровнем и званием; открытые достижения в `reward.unlocked`.
- [x] Given те же данные when `previewBook()` then `xp` и `newAuthor` совпадают с последующим `addBook()`, а полка не меняется.
- [x] Given неверные поля when `addBook()` then `APIError.validation` с текстами веб-мока («Укажи название книги» … «Дата не может быть в будущем»).
- [x] Given несуществующий id when `deleteBook()` then `APIError.notFound`.
- [x] Given `addBook()` с persist when приложение перезапущено then книга на месте.

## Notes

Веб-мок удалён из репозитория: его тесты (`src/shared/api/mock/server.test.ts`, `engine/rules.test.ts`) — в истории
git до удаления, форматы и тексты ошибок — в `docs/api.md`.

Главная от этого тикета не зависит, его можно делать параллельно с 012–016.

## Implementation notes

- `QuestAPI` получил `listBooks(query:)`, `previewBook`, `addBook`, `deleteBook(id:)`, `listAuthors`,
  `listAchievements`; формы контракта — в `Contracts.swift` (`Reward.levelUp` кодируется как `null`).
- `Rules`: карточки авторов с редкостью (2/3/5 книг), 9 достижений, `reward` с `levelUp` и `unlocked`, как в
  `rules.ts`. `MockQuestServer`: проверка полей в порядке `docs/api.md`, очистка названия и автора, `newID`.
- `MockBooksTests` — случаи из `server.test.ts` и `rules.test.ts` плюс критерии тикета (уровень 5 → 6 «Мудрец»,
  первая книга, повтор автора, ошибки валидации по порядку, `not_found`, persist после перезапуска).
- «Неизвестный жанр» в Swift недостижим: `Genre` — enum; текст остаётся за бэкендом (`docs/api.md`).
- `AbortSignal` и «возвращает копии» из веб-тестов не переносились: в Swift это отмена `Task` и типы-значения.
- Проверено: `make check`. Экранов у этих операций пока нет.

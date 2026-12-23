# 011: Фейковый сервер на Swift: книги, авторы и достижения

Status: ready
Spec: ../specs/003-ios-foundation-home.md
Blocked by: 010
Board: нет (данные для следующих экранов)

## Behaviour

Остальные операции `QuestAPI` по правилам веб-мока: `previewBook`, `addBook`, `listBooks(query:)`,
`deleteBook`, `listAuthors`, `listAchievements`.

## Acceptance criteria

- [ ] Given случаи из `server.test.ts` и тестов правил веб-мока when те же вызовы в XCTest then те же результаты.
- [ ] Given книга нового автора when `addBook()` then `reward.xp == book.xp` и включает бонус +40, `reward.newAuthor == true`.
- [ ] Given книга, пересекающая порог уровня when `addBook()` then `reward.levelUp` с новым уровнем и званием; открытые достижения в `reward.unlocked`.
- [ ] Given те же данные when `previewBook()` then `xp` и `newAuthor` совпадают с последующим `addBook()`, а полка не меняется.
- [ ] Given неверные поля when `addBook()` then `APIError.validation` с текстами веб-мока («Укажи название книги» … «Дата не может быть в будущем»).
- [ ] Given несуществующий id when `deleteBook()` then `APIError.notFound`.
- [ ] Given `addBook()` с persist when приложение перезапущено then книга на месте.

## Notes

Веб-мок удалён из репозитория: его тесты (`src/shared/api/mock/server.test.ts`, `engine/rules.test.ts`) — в истории
git до удаления, форматы и тексты ошибок — в `docs/api.md`.

Главная от этого тикета не зависит, его можно делать параллельно с 012–016.

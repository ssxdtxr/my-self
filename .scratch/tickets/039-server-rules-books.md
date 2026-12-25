# 039: Сервер — правила и книги

Status: review
Spec: ../specs/009-backend-accounts.md
Blocked by: none

## Behaviour

`server/` отдаёт все операции `docs/api.md` по HTTP для одной полки в памяти. Правила — перенос `Rules.swift`,
итоги совпадают с фикстурами мока.

## Acceptance criteria

- [x] `npm test` в `server/` (только `node --test`, без зависимостей) зелёный.
- [x] Для каждого сценария фикстур (`demo`, `empty`, `newbie`, `streak-lost`, `quests-done`, `legend`, demo на 20 и
      21 декабря) `GET /api/summary` равен `ios/ReadingQuestTests/Fixtures/summary-*.json`.
- [x] `listBooks` (поиск, новые сверху, `total`), `previewBook`, `addBook` (награда, тексты и порядок валидации,
      «Неизвестный жанр»), `deleteBook` (`not_found` «Книга уже удалена»), `listAuthors` (порядок, редкость),
      `listAchievements`, `loadExample` (id `example-N`) — как у мока.
- [x] `X-Local-Date` в пределах ±1 дня — «сегодня» читателя; иначе дата сервера.
- [x] Ошибки — JSON `{ code, message }`, неизвестный путь — `not_found`, кривой JSON — `validation`.

## Implementation notes (26.12.2026)

- `server/src`: `dates.ts` (календарь в UTC по строкам), `contracts.ts`, `rules.ts` (перенос `Rules.swift`),
  `scenarios.ts`, `store.ts` (`BookStore`, `MemoryStore`), `shelf.ts` (операции, `withXP`, валидация), `http.ts`,
  `app.ts` (`createApp` со стратегией `authenticate` — её даст 040).
- Паритет: `test/parity.test.ts` читает `ios/ReadingQuestTests/Fixtures/summary-*.json` — все 8 совпадают.
- Отличие от мока: сервер отвергает несуществующие даты («2026-02-30») той же ошибкой формата — мок проверяет
  только шаблон.
- Проверено: `npm test` — 18 тестов.

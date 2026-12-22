# 010: Фейковый сервер на Swift отдаёт сводку главной по тем же правилам, что веб

Status: review
Spec: ../specs/003-ios-foundation-home.md
Blocked by: 009
Board: «02 · Главная»

## Behaviour

Контракт `QuestAPI` и `MockQuestServer` (actor) с `getSummary()`: уровень и звание, XP, счётчики, серия,
8 недель, квесты недели, 3 последние книги с `xp`, `questsResetAt`. Сценарии и параметры задаются
аргументами запуска.

## Acceptance criteria

- [x] Given `-scenario demo -now 2026-12-16` when `getSummary()` then числа совпадают с веб-моком (xp, level, levelTitle, счётчики, weekStreak, recentWeeks, quests, recentBooks и их xp).
- [x] Given сценарии empty, newbie, streak-lost, quests-done, legend when `getSummary()` then значения совпадают с вебом для той же даты.
- [x] Given среда 2026-12-16 when `getSummary()` then `questsResetAt == "2026-12-21"`.
- [x] Given `-fail getSummary -failWith network` when `getSummary()` then `APIError.network` с русским текстом; без `-failWith` — `unavailable`; `-fail all` ломает все операции.
- [x] Given `-latency 1500` when `getSummary()` then ответ не раньше чем через 1,5 с.
- [x] Given `-persist 0` then ничего не пишется на диск; иначе данные лежат JSON-файлом на сценарий в Application Support.
- [x] Given неизвестный аргумент или значение then используется значение по умолчанию (как в `config.ts`).

## Notes

- Модели `Codable`, `Sendable`, поля как в `contracts.ts`. `APIError { code, message }`, коды network,
  unavailable, validation, notFound, server.
- Правила (`docs/game-rules.md`) и сиды (`scenarios.ts`) переносятся из `src/shared/api/mock`.
  Ожидаемые числа берутся из тестов веб-мока или из прогона веб-мока с той же датой, а не придумываются.
- Внедряемые часы `now`, никаких `Date()` в коде правил.
- `QuestAPI` пока содержит только `getSummary`; остальные операции добавляются в протокол вместе с реализацией
  в 011 (так нет заглушек, которые падают). `APIOperation` перечисляет все операции для `-fail`.
- Эталоны: `ios/scripts/export-mock-fixtures.mjs` (`make fixtures`) прогоняет веб-мок и сохраняет сводки всех
  сценариев на 16.12.2026, а также demo на воскресенье 20.12 и понедельник 21.12.

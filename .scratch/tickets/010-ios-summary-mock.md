# 010: Фейковый сервер на Swift отдаёт сводку главной по тем же правилам, что веб

Status: ready
Spec: ../specs/003-ios-foundation-home.md
Blocked by: 009
Board: «02 · Главная»

## Behaviour

Контракт `QuestAPI` и `MockQuestServer` (actor) с `getSummary()`: уровень и звание, XP, счётчики, серия,
8 недель, квесты недели, 3 последние книги с `xp`, `questsResetAt`. Сценарии и параметры задаются
аргументами запуска.

## Acceptance criteria

- [ ] Given `-scenario demo -now 2026-12-16` when `getSummary()` then числа совпадают с веб-моком (xp, level, levelTitle, счётчики, weekStreak, recentWeeks, quests, recentBooks и их xp).
- [ ] Given сценарии empty, newbie, streak-lost, quests-done, legend when `getSummary()` then значения совпадают с вебом для той же даты.
- [ ] Given среда 2026-12-16 when `getSummary()` then `questsResetAt == "2026-12-21"`.
- [ ] Given `-fail getSummary -failWith network` when `getSummary()` then `APIError.network` с русским текстом; без `-failWith` — `unavailable`; `-fail all` ломает все операции.
- [ ] Given `-latency 1500` when `getSummary()` then ответ не раньше чем через 1,5 с.
- [ ] Given `-persist 0` then ничего не пишется на диск; иначе данные лежат JSON-файлом на сценарий в Application Support.
- [ ] Given неизвестный аргумент или значение then используется значение по умолчанию (как в `config.ts`).

## Notes

- Модели `Codable`, `Sendable`, поля как в `contracts.ts`. `APIError { code, message }`, коды network,
  unavailable, validation, notFound, server.
- Правила (`docs/game-rules.md`) и сиды (`scenarios.ts`) переносятся из `src/shared/api/mock`.
  Ожидаемые числа берутся из тестов веб-мока или из прогона веб-мока с той же датой, а не придумываются.
- Внедряемые часы `now`, никаких `Date()` в коде правил.
- Остальные операции объявлены в протоколе, реализуются в 011.

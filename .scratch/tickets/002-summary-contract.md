# 002: Сводка отдаёт последние книги, их опыт и дату смены квестов

Status: review
Spec: ../specs/001-home.md
Blocked by: none
Board: «02 · Главная» («Последние трофеи»)

## Behaviour

Контракт: `Book.xp`, `Summary.recentBooks` (≤3, новые первыми), `Summary.questsResetAt`.

## Acceptance criteria

- [ ] Given сценарий demo when `getSummary()` then `recentBooks` — 3 самые новые книги, у каждой `xp > 0`.
- [ ] Given книга нового автора when `addBook()` then её `xp` включает бонус за нового автора и совпадает с `reward.xp`.
- [ ] Given сегодня среда 2026-12-16 when `getSummary()` then `questsResetAt === '2026-12-21'`.
- [ ] Given пустой сценарий when `getSummary()` then `recentBooks` пуст.

## Notes

Скилл `api-contract`: мок, `docs/api.md`, `docs/game-rules.md`, тесты вместе. XP сидов пересчитать
хронологически. Старые сохранённые в localStorage книги без `xp` — пересчитать при чтении.

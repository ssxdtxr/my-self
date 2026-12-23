# 018: Операция API «загрузить пример» в контракте и моке

Status: ready
Spec: ../specs/004-ios-first-launch.md
Blocked by: none
Board: none (данные для «12 · Загрузка примера»)

## Behaviour

Сервер умеет заменить книги читателя книгами примера и вернуть новую сводку. Экраны пока не меняются.

## Acceptance criteria

- [ ] Given `QuestAPI` then есть `loadExample() async throws -> Summary` и `APIOperation.loadExample`.
- [ ] Given сценарий `empty` (и любой другой) on 16.12.2026 when `loadExample` then сводка равна эталонной
      `summary-demo.json`, а следующий `getSummary` возвращает то же.
- [ ] Given у читателя были свои книги when `loadExample` then их больше нет — только 9 книг примера.
- [ ] Given `-persist` по умолчанию when `loadExample` then после перезапуска сервера книги примера на месте.
- [ ] Given `-fail loadExample -failWith network` then `APIError(code: .network)` и книги не изменились.
- [ ] Given `-latency 300` then ответ не раньше чем через 300 мс.
- [ ] `docs/api.md`: строка `loadExample` — `POST /api/example` → `Summary`.

## Notes

Через скилл `api-contract`: `Core/API`, `MockQuestServer` (`call(.loadExample)`), `docs/api.md`, XCTest.
Книги примера — `Scenarios` для `demo` относительно «сегодня» мока, с новыми id (`example-N`), XP пересчитан
сервером как при добавлении.

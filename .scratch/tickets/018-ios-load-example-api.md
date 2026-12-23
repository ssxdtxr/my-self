# 018: Операция API «загрузить пример» в контракте и моке

Status: review
Spec: ../specs/004-ios-first-launch.md
Blocked by: none
Board: none (данные для «12 · Загрузка примера»)

## Behaviour

Сервер умеет заменить книги читателя книгами примера и вернуть новую сводку. Экраны пока не меняются.

## Acceptance criteria

- [x] Given `QuestAPI` then есть `loadExample() async throws -> Summary` и `APIOperation.loadExample`.
- [x] Given сценарий `empty` (и любой другой) on 16.12.2026 when `loadExample` then сводка равна эталонной
      `summary-demo.json`, а следующий `getSummary` возвращает то же.
- [x] Given у читателя были свои книги when `loadExample` then их больше нет — только 9 книг примера.
- [x] Given `-persist` по умолчанию when `loadExample` then после перезапуска сервера книги примера на месте.
- [x] Given `-fail loadExample -failWith network` then `APIError(code: .network)` и книги не изменились.
- [x] Given `-latency 300` then ответ не раньше чем через 300 мс.
- [x] `docs/api.md`: строка `loadExample` — `POST /api/example` → `Summary`.

## Notes

Через скилл `api-contract`: `Core/API`, `MockQuestServer` (`call(.loadExample)`), `docs/api.md`, XCTest.
Книги примера — `Scenarios` для `demo` относительно «сегодня» мока, с новыми id (`example-N`), XP пересчитан
сервером как при добавлении.

## Implementation notes (24.12.2026)

- `QuestAPI.loadExample()`, `APIOperation.loadExample`; в моке — книги `demo` с id `example-N`, XP через `withXP`,
  запись в файл текущего сценария. `getSummary` и `loadExample` строят сводку одной функцией.
- Сводка после `loadExample` равна эталонной `summary-demo.json` с id `example-N` (`MockExampleTests`).
- `make check` прошёл.

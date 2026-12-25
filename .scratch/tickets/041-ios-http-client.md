# 041: Приложение — HTTP-клиент и сессия

Status: review
Spec: ../specs/009-backend-accounts.md
Blocked by: 040

## Behaviour

`HTTPQuestAPI` реализует `QuestAPI` поверх сервера, `AccountAPI` — вход. Сессия (адрес, имя, токен) в Keychain.

## Acceptance criteria

- [x] Каждая операция — свой метод и путь, `Authorization`, `X-Local-Date` (из `AppDependencies.now`), JSON как в
      контракте (unit со стабом `URLProtocol`).
- [x] Ошибки: тело `{ code, message }` → `APIError`; нет связи → `network`; 503 → `unavailable`; 5xx и непонятный
      ответ → `server`; 401 → `unauthorized`.
- [x] `APIError.Code.unauthorized` в контракте и `docs/api.md`.
- [x] Сессия сохраняется в Keychain, читается при запуске и удаляется при выходе (unit).
- [x] Адрес нормализуется: без схемы — `https://`, без завершающего `/`; кривой — «Проверь адрес сервера».
- [x] `make integration` поднимает локальный сервер и гоняет клиент против него: вход, книга, итоги, выход.

## Implementation notes (26.12.2026)

- `Core/Server`: `HTTPTransport` (JSON, заголовки, ошибки → `APIError`), `HTTPQuestAPI` (`Authorization`,
  `X-Local-Date`, колбэк `onUnauthorized` для 042), `HTTPAccountAPI` + `AccountSession` + `ServerAddress`,
  `SessionStore` (`KeychainSessionStore`, доступ после первой разблокировки, только это устройство;
  `MemorySessionStore`).
- `APIError.Code.unauthorized`; форма книги показывает его текст без «Повторить», ошибка загрузки — текст сервера.
- `NSAllowsLocalNetworking` в Info.plist: http разрешён только в домашней сети.
- `make integration` поднимает `server/` с базой в памяти и гоняет `ServerIntegrationTests` (регистрация, книга,
  итоги, авторы, медали, пример, выход, повторный вход, отказ в пустом названии); сервер всегда останавливается.
- Проверено: unit (179 + новые), `make integration` — 2 теста против настоящего сервера.

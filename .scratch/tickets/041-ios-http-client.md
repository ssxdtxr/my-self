# 041: Приложение — HTTP-клиент и сессия

Status: in-progress
Spec: ../specs/009-backend-accounts.md
Blocked by: 040

## Behaviour

`HTTPQuestAPI` реализует `QuestAPI` поверх сервера, `AccountAPI` — вход. Сессия (адрес, имя, токен) в Keychain.

## Acceptance criteria

- [ ] Каждая операция — свой метод и путь, `Authorization`, `X-Local-Date` (из `AppDependencies.now`), JSON как в
      контракте (unit со стабом `URLProtocol`).
- [ ] Ошибки: тело `{ code, message }` → `APIError`; нет связи → `network`; 503 → `unavailable`; 5xx и непонятный
      ответ → `server`; 401 → `unauthorized`.
- [ ] `APIError.Code.unauthorized` в контракте и `docs/api.md`.
- [ ] Сессия сохраняется в Keychain, читается при запуске и удаляется при выходе (unit).
- [ ] Адрес нормализуется: без схемы — `https://`, без завершающего `/`; кривой — «Проверь адрес сервера».
- [ ] `make integration` поднимает локальный сервер и гоняет клиент против него: вход, книга, итоги, выход.

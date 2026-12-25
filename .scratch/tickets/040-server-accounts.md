# 040: Сервер — аккаунты, база, Docker

Status: review
Spec: ../specs/009-backend-accounts.md
Blocked by: 039

## Behaviour

Регистрация и вход по имени и паролю, токен в `Authorization: Bearer`, у каждого читателя своя полка в SQLite.
Сервер собирается в Docker и описан в `docs/server.md`.

## Acceptance criteria

- [x] `register` / `login` / `logout` / `me` и тексты ошибок из спеки; имя без учёта регистра.
- [x] Без токена или с чужим/удалённым — `unauthorized` «Войди в аккаунт заново» (401); `health` без токена.
- [x] Пароль — scrypt с солью, токен хранится как SHA-256; пять неудачных входов — минута ожидания.
- [x] Полки разных читателей не пересекаются; после перезапуска сервера книги на месте (файл SQLite).
- [x] `server/Dockerfile`, `docs/server.md` (запуск локально, Docker, VPS + Caddy), `docs/api.md` — раздел входа.

## Implementation notes (26.12.2026)

- `database.ts` (SQLite: readers, tokens, books), `sqlite-store.ts`, `accounts.ts` (scrypt, токены SHA-256,
  блокировка после 5 неудач, маршруты `/api/auth/*`), `main.ts` (`PORT`, `DATABASE`).
- Имена уникальны без учёта регистра и для кириллицы: отдельный `name_key` в нижнем регистре (NOCASE в SQLite
  знает только латиницу — тест «Лена»/«лена» это поймал).
- `Dockerfile` написан, но не собирался: сборка скачивает образ `node:22-alpine`. Сервер проверен запуском
  `npm start` с файлом базы: регистрация, пример, итоги (1758 XP, 9 книг).
- `docs/server.md`, `docs/api.md` (вход и HTTP), `AGENTS.md`, `README.md`.
- Проверено: `npm test` — 24 теста.

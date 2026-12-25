# 040: Сервер — аккаунты, база, Docker

Status: in-progress
Spec: ../specs/009-backend-accounts.md
Blocked by: 039

## Behaviour

Регистрация и вход по имени и паролю, токен в `Authorization: Bearer`, у каждого читателя своя полка в SQLite.
Сервер собирается в Docker и описан в `docs/server.md`.

## Acceptance criteria

- [ ] `register` / `login` / `logout` / `me` и тексты ошибок из спеки; имя без учёта регистра.
- [ ] Без токена или с чужим/удалённым — `unauthorized` «Войди в аккаунт заново» (401); `health` без токена.
- [ ] Пароль — scrypt с солью, токен хранится как SHA-256; пять неудачных входов — минута ожидания.
- [ ] Полки разных читателей не пересекаются; после перезапуска сервера книги на месте (файл SQLite).
- [ ] `server/Dockerfile`, `docs/server.md` (запуск локально, Docker, VPS + Caddy), `docs/api.md` — раздел входа.

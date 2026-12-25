# Server

`server/` is the backend of the app: every operation of `docs/api.md` plus accounts, over HTTP, with books in a
SQLite file. Node 22.18+ and nothing else: no packages, no build step (Node runs the TypeScript as is).

```sh
cd server
npm test     # rules parity with the iOS mock, book operations, accounts (node --test)
npm start    # http://localhost:8080/api/health, database in server/data/quest.db
```

Environment: `PORT` (8080), `DATABASE` (path of the SQLite file, `data/quest.db`).

## Rules parity

The rules (`src/rules.ts`) are a port of `ios/ReadingQuest/Core/Mock/Rules.swift`. `test/parity.test.ts` checks the
server against the same reference summaries as `MockSummaryParityTests` (`ios/ReadingQuestTests/Fixtures`).
A rules change touches both and the fixtures, on purpose.

## The phone and the server

In the app: Главная → the account button in the header → «Аккаунт»: the server's address, a name, a password.

- **At home, for a try:** run `npm start` on the Mac, and on the phone (same Wi-Fi) enter `http://<mac-name>.local:8080`.
  iOS lets plain HTTP through only on the local network.
- **For real:** iOS needs HTTPS. Any small VPS with Docker will do:

```sh
docker build -t reading-quest server
docker run -d --name reading-quest --restart unless-stopped -p 127.0.0.1:8080:8080 -v quest-data:/data reading-quest
```

and Caddy in front of it for the certificate (`/etc/caddy/Caddyfile`):

```
quest.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

The address in the app is then `https://quest.example.com`. Back up the `quest-data` volume (one SQLite file).

## Security

Passwords are salted scrypt hashes; a session is a random 32-byte token, stored as its SHA-256. Five failed
sign-ins in a row lock the name for a minute. Signing out deletes the token. There is no password reset: no e-mail.

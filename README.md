# Книжный квест

Игровой дневник чтения для iPhone: записывай прочитанные книги и авторов, получай опыт, уровни, недельные квесты,
серию, редкость авторов и медали. Нативное приложение на SwiftUI.

```sh
cd ios
make check   # линтеры, unit- и UI-тесты на симуляторе iPhone 15
make run     # собрать и запустить в симуляторе (на моковом сервере)
```

- Сборка, запуск, аргументы мока, скриншоты: `docs/ios.md`
- На телефон через SideStore (без платного аккаунта, обновления после каждого пуша): добавь источник
  `https://github.com/ssxdtxr/my-self/releases/download/sidestore/source.json` — подробно в `docs/ios.md`
- Дизайн: https://claude.ai/artifact/NNpayNEypJMjnNiUw8pZHH (`docs/design.md`)
- Сервер с аккаунтами (Node 22, без зависимостей): `cd server && npm test && npm start` — `docs/server.md`
- API и моки: `docs/api.md` · правила игры: `docs/game-rules.md`
- Правила разработки: `AGENTS.md` · процесс: `docs/agents/workflow.md` · харнесс: `docs/agents/harness.md`

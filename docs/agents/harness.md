# Харнесс разработки

Всё, что помогает людям и агентам вести проект одинаково: проверки, правила, моки, помощники Claude Code.

## Проверки (в `ios/`)

| Команда            | Что делает                                                              |
| ------------------ | ----------------------------------------------------------------------- |
| `make lint`        | SwiftFormat `--lint` и SwiftLint `--strict`                             |
| `make test`        | unit-тесты (XCTest) и UI-тесты (XCUITest) на симуляторе iPhone 15       |
| `make check`       | всё перечисленное подряд; это и есть «готово»                           |
| `make screenshots` | UI-тесты со скриншотами состояний в `ios/build/screenshots`             |
| `make format`      | исправить форматирование и то, что SwiftLint умеет чинить сам           |

В CI (`.github/workflows/ios.yml`) на macOS выполняется `make check` с теми же версиями линтеров. После успешного
CI на `main` `.github/workflows/release.yml` собирает `.ipa` для SideStore (`make ipa`) и обновляет источник.

## Моковый сервер

`ios/ReadingQuest/Core/Mock` — фальшивый бэкенд внутри приложения с тем же контрактом, что будет у настоящего
(`docs/api.md`). Игровые правила считаются там же, интерфейс только показывает. Состояние задаётся аргументами
запуска: `-scenario empty`, `-latency 3000`, `-fail getSummary -failWith network`, `-persist 0`, `-now 2026-12-16`
(`docs/ios.md`).

## Правила для агентов

- `AGENTS.md` — главное: стек, архитектура, правила, что значит «готово». Читается любым агентом.
- `CLAUDE.md` — подключает `AGENTS.md` и добавляет особенности Claude Code.
- `docs/agents/workflow.md` — процесс: уточнение → спека → тикеты → TDD → проверка → ревью → передача.
- `docs/agents/issue-tracker.md` — спеки и тикеты в `.scratch/`, шаблон тикета и статусы.
- `docs/api.md`, `docs/game-rules.md`, `docs/design.md`, `docs/ios.md` — контракт, правила игры, дизайн, сборка.

## Субагенты (`.claude/agents/`)

| Агент           | Когда                                                                       | Может менять файлы |
| --------------- | --------------------------------------------------------------------------- | ------------------ |
| `spec-writer`   | спланировать экран или фичу: спека и тикеты в `.scratch/`                   | только `.scratch/` |
| `code-reviewer` | после реализации, в чистом контексте: правила проекта и соответствие тикету | нет                |

## Скиллы (`.claude/skills/`)

| Скилл              | Для чего                                                      |
| ------------------ | ------------------------------------------------------------- |
| `write-spec`       | спека экрана или фичи, вопросы по одному с рекомендацией      |
| `slice-tickets`    | нарезка спеки на вертикальные тикеты                          |
| `implement-ticket` | полный цикл тикета: RED → GREEN → REFACTOR → проверки → ревью |
| `verify-ui`        | проверка экрана в симуляторе по таблице состояний             |
| `api-contract`     | изменение контракта сразу во всех местах                      |
| `mock-scenario`    | новый сценарий данных, чтобы состояние открывалось аргументом |

## Хуки и права (`.claude/settings.json`, скрипты в `.claude/hooks/`)

Хуки и права остались со времён веб-версии и ещё не переведены на iOS (менять их должен человек, не агент):

| Событие                 | Скрипт                | Что делает сейчас                                                                                    |
| ----------------------- | --------------------- | ---------------------------------------------------------------------------------------------------- |
| SessionStart            | `session-context.mjs` | показывает ветку, число незакоммиченных файлов и открытые тикеты                                     |
| PreToolUse: Bash        | `guard-bash.mjs`      | блокирует force push, `reset --hard`, `clean -f`, сброс всех изменений, `--no-verify`, `branch -D` … |
| PreToolUse: Edit/Write  | `protect-files.mjs`   | не даёт править `.env*`, `.github/`, сгенерированные папки                                           |
| PostToolUse: Edit/Write | `format-file.mjs`     | Prettier/ESLint из `node_modules` — для Swift ничего не делает                                       |
| Stop                    | `stop-check.mjs`      | проверяет только файлы в `src/` — для iOS не срабатывает                                             |

Что стоит поменять: `format-file.mjs` — SwiftFormat для `ios/**/*.swift`; `stop-check.mjs` — `make lint`, если
менялись `.swift`-файлы; `protect-files.mjs` — запрет на `ios/ReadingQuest.xcodeproj` и `ios/build`; в правах
заменить `npm`/`npx` на `make lint|test|check|screenshots`, `swiftformat`, `swiftlint`.

Личные настройки — в `.claude/settings.local.json` (не в git).

# 017: Каждый пуш в main приходит обновлением на телефон через SideStore

Status: review
Spec: none (решения в обсуждении 23.12.2026, записаны ниже)
Blocked by: none
Board: none

## Behaviour

Пользователь один раз ставит на iPhone SideStore и добавляет в него источник «Книжный квест» по ссылке из
README. После этого каждый пуш в `main`, прошедший iOS-CI, через 15–20 минут появляется в SideStore как
обновление: «Обновить» ставит новую версию поверх старой, книги сохраняются. Apple Developer Program не нужен:
SideStore сам подписывает приложение бесплатным Apple ID пользователя и продлевает подпись раз в 7 дней.

## Acceptance criteria

- [x] Given пуш в `main` и успешный iOS-CI when CI закончился then workflow `release.yml` собирает неподписанный
      `ReadingQuest.ipa` (Release, `generic/platform=iOS`, без подписи) и публикует его в GitHub Release
      `build-<номер>` с пометкой prerelease.
- [x] Given упавший iOS-CI then релиз не создаётся.
- [x] Given новая сборка then её `CFBundleVersion` = номер запуска (растёт с каждой сборкой),
      `CFBundleShortVersionString` = `0.1.<номер>`, чтобы SideStore видел новую версию.
- [x] Given новая сборка then `sidestore/source.json` (формат источника AltStore/SideStore: имя, bundle id
      `app.readingquest.ios`, версия, дата, размер, ссылка на `.ipa`, иконка) обновлён и отдаётся по постоянному
      адресу (raw-ссылка на ветку `main` или Release `latest`), который не меняется между сборками.
- [ ] Given пользователь добавил источник в SideStore then приложение видно с иконкой и названием «Книжный квест»;
      после новой сборки SideStore показывает обновление.
- [x] Given у приложения нет иконки сейчас then добавлен `AppIcon` 1024×1024 в стиле дизайна (глина, фиолетовый
      фон с орбами, книга) и он виден на экране «Домой» в симуляторе (скриншот).
- [x] Given обновление поверх старой версии then данные мока (книги в Application Support) не теряются.
- [x] `docs/ios.md` — раздел «На телефон через SideStore»: установка SideStore, режим разработчика, добавление
      источника, что делать, если подпись истекла; ссылка на источник в README.

## Notes

- Почему SideStore, а не TestFlight: пользователь не хочет платить 99 $ в год за Apple Developer Program.
  Если позже захочет TestFlight — отдельный тикет, `source.json` тогда можно удалить.
- Репозиторий публичный, поэтому минуты macOS-раннера бесплатны и собирать можно на каждый пуш.
- Триггер: `workflow_run` по iOS-CI с `conclusion == success` и веткой `main`, плюс `workflow_dispatch` для ручного
  запуска. Сборка не повторяет тесты.
- Неподписанный `.ipa`: `xcodebuild archive … CODE_SIGNING_ALLOWED=NO`, затем `Payload/ReadingQuest.app` → zip.
  SideStore переподписывает его сам.
- Обновлять `source.json` в `main` коммитом из CI нельзя без разрешения пользователя на запись в ветку (бесконечный
  цикл CI, лишние коммиты) — предпочтительно класть `source.json` ассетом в постоянный Release `latest`
  и перезаписывать его; ссылка `…/releases/download/latest/source.json` не меняется.
- Права workflow: `contents: write` только для `release.yml`. Секреты не нужны.
- Хранить последние ~10 релизов `build-*`, старые удалять, чтобы не копились.
- Первая установка SideStore требует Mac один раз (pairing file) — это шаг пользователя, в CI не автоматизируется.
- Ограничения бесплатного Apple ID (до 3 приложений, продление раз в 7 дней) записать в `docs/ios.md`.
- `.github/` меняется по этому тикету с ведома пользователя (он попросил оформить тикет).

## Implementation notes (23.12.2026)

- `make ipa BUILD=<n>`: Release-сборка для `generic/platform=iOS` без подписи, `Payload/ReadingQuest.app` → zip
  (2,3 МБ). Версии — через `CURRENT_PROJECT_VERSION` / `MARKETING_VERSION`, Info.plist берёт их из настроек.
- Источник лежит в постоянном релизе с тегом `sidestore` (не `latest`: путь `/releases/latest/…` у GitHub значит
  «последний релиз»). `ios/scripts/sidestore_source.py` дописывает новую версию первой и хранит 10 последних;
  повторная сборка с тем же номером заменяет запись. Проверено локально: 12 сборок подряд → в списке 12…3.
- Иконка: глиняная «полка» на фоне с орбами, отрисована SwiftUI `ImageRenderer` из `shelf-lg.svg`, без альфы.
  На экране «Домой» название обрезается до «Книжный…» — так iOS показывает длинные имена.
- Проверено в симуляторе: иконка на «Домой»; установка сборки 2 поверх сборки 1 сохраняет `MockServer/demo.json`.
- После пуша 53e7ffa: iOS-CI прошёл, `release.yml` (run 51307902402) создал `build-1` (0.1.1, 2,3 МБ) и релиз
  `sidestore`; `source.json`, `.ipa` и иконка скачиваются (200). Упавший CI релиз не запускает — условие в `if`.
- Не проверено: установка и обновление через SideStore на телефоне — ждёт пользователя.

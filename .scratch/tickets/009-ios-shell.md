# 009: iOS-приложение запускается в симуляторе с таб-баром и заглушками разделов

Status: review
Spec: ../specs/003-ios-foundation-home.md
Blocked by: none
Board: «02 · Главная» (таб-бар, фон), заглушки «Скоро»

## Behaviour

Приложение «Книжный квест» открывается на iPhone 15 (iOS 17.5). Белый фон с размытыми фиолетовым,
коралловым и мятным пятнами. Внизу стеклянная капсула из четырёх иконок (Главная, Полка, Авторы, Награды)
и отдельная белая стеклянная кнопка «+». Главная пока пустой экран с заголовком «Книжный квест».
Полка, Авторы, Награды — заглушки «Скоро здесь появится» с кнопкой «На главную». «+» открывает шторку
«Скоро здесь можно будет добавить книгу» с кнопкой «Закрыть».

## Acceptance criteria

- [x] Given чистый клон when `make generate && make check` в `ios/` then проект собирается, линтеры и тесты зелёные.
- [x] Given запуск when открыто приложение then выбрана «Главная», видны фон, капсула таб-бара и кнопка «+».
- [x] Given главная when нажата «Награды» then заглушка раздела «Награды», вкладка помечена как выбранная; «На главную» возвращает на главную.
- [x] Given любая вкладка when нажат «+» then открывается шторка-заглушка; свайп вниз и «Закрыть» её закрывают.
- [x] Given VoiceOver when фокус на таб-баре then метки «Главная», «Полка», «Авторы», «Награды», «Добавить прочитанную книгу».
- [x] Given push в GitHub when CI then job iOS на macOS выполняет `make check` и проходит.

## Notes

- `ios/project.yml` (XcodeGen), `.xcodeproj` в .gitignore. iOS 17.0, только iPhone, портрет, светлая тема,
  Swift 5.10, strict concurrency `complete`. Bundle id `app.readingquest.ios`.
- `ios/Makefile`: generate, lint (SwiftFormat --lint, SwiftLint), test (xcodebuild, iPhone 15, iOS 17.5), check.
- DesignSystem: цветовые токены из `global.css`, шрифты Unbounded и Inter (OFL, с лицензией) с Dynamic Type,
  модификатор стекла, фон с пятнами, иконки таб-бара из `quest-icons` в Asset Catalog (SVG, при сбоях — PNG).
- UI-тест на переходы по вкладкам и шторку.
- `docs/ios.md` (сборка, запуск, скриншот `xcrun simctl io booted screenshot`), iOS-шаги в
  `docs/agents/workflow.md` и скилле `verify-ui`; `README.md` — ссылка на `docs/ios.md`.
- Симулятор «iPhone 15» создаётся `make simulator`, если его нет (на Mac был только рантайм iOS 17.5).
- Скриншоты экранов: `make screenshots` (UI-тесты вызывают `saveScreenshot`).
- CI: образ macos-14 выведен из оборота, job идёт на macos-latest (Xcode 26.6, симулятор iPhone 17 Pro), первый прогон зелёный за ~10 минут.

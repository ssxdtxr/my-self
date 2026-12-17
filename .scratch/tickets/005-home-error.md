# 005: Ошибка загрузки главной и повтор

Status: review
Spec: ../specs/001-home.md
Blocked by: 003
Board: «Ошибки загрузки · Главная»

## Acceptance criteria

- [ ] Given `fail=getSummary&failWith=network` then «Не удалось загрузить прогресс» и «Нет связи. Проверь интернет.» в `role="alert"`.
- [ ] Given `failWith=unavailable` или `server` then текст «Сервер не ответил. Попробуй ещё раз.»
- [ ] Given ошибка when нажать «Повторить» then кнопка `disabled` с «Загружаем…», после успеха — главная.
- [ ] Таб-бар доступен в состоянии ошибки.

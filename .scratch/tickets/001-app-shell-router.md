# 001: Таб-бар и маршруты на TanStack Router

Status: review
Spec: ../specs/001-home.md
Blocked by: none
Board: «02 · Главная» (таб-бар)

## Behaviour

Внизу таб-бар из пяти иконок; переходы между `/`, `/shelf`, `/authors`, `/awards`, `/add`. Разделы кроме
главной — заглушки «Скоро» с кнопкой «На главную».

## Acceptance criteria

- [ ] Given открыта `/` when нажать «Полка» then открыта `/shelf` с заглушкой «Скоро здесь появится».
- [ ] Given открыт раздел when смотрим таб-бар then у активной кнопки `aria-current="page"`.
- [ ] Given `?scenario=empty&latency=0` when перейти на любую вкладку и обратно then параметры в URL сохранены.
- [ ] Given неизвестный путь when открыть then показана заглушка с кнопкой «На главную».

## Notes

`@tanstack/react-router`, маршруты в коде в `src/app/router`; mock-параметры — типизированный `validateSearch`
на корневом маршруте. Тесты — через `createMemoryHistory`. Установка пакета требует подтверждения.

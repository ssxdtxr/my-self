# 007: Анимации главной с учётом reduced motion

Status: review
Spec: ../specs/001-home.md
Blocked by: 003, 004, 005, 006
Board: «02 · Главная» (Main, кликабельный прототип)

## Acceptance criteria

- [x] Карточки появляются каскадом, XP и счётчики досчитываются, полоска уровня заполняется.
- [x] Given `prefers-reduced-motion: reduce` then сразу финальные значения, без каскада.
- [x] Тесты проверяют финальные значения независимо от анимаций.

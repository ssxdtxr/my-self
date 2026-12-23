# Design

- Canvas with every screen and state: https://claude.ai/artifact/NNpayNEypJMjnNiUw8pZHH
  (rows: main screens · secondary screens · loading · empty states · load/save errors; board "Main" is clickable).
- Earlier working prototype (logic, motion ideas): `prototypes/reading-quest` in the book-club repository.
- Tokens: `ios/ReadingQuest/DesignSystem` — `Palette` (colours), `Typography` (Unbounded for headings, Inter for
  text, Dynamic Type), `glass` modifier, `OrbBackground`.
- Icons: clay icons as static SVG in `ios/ReadingQuest/Resources/Assets.xcassets/Icons`, `<name>-sm` and
  `<name>-lg` (from 32 pt); use `QuestIconView`, never draw new ones inline.
- Visual language: white background with soft violet/coral/mint blurred orbs, frosted glass cards, clay icons;
  motion is rich but always respects Reduce Motion.

# Design

- Canvas with every screen and state: https://claude.ai/artifact/NNpayNEypJMjnNiUw8pZHH
  (rows: main screens · secondary screens · loading · empty states · load/save errors; board "Main" is clickable).
- Earlier working prototype (logic, motion ideas): `prototypes/reading-quest` in the book-club repository.
- Icons: `src/shared/ui/quest-icons` (README: metaphors and states); gallery at `/icons.html`.
- Tokens: `src/app/styles/global.css` (`--color-*`, `--font-display`, `glass` utility).
- Visual language: white background with soft violet/coral/mint blurred orbs, frosted glass cards,
  Unbounded for headings, Inter for text, clay icons; motion is rich but always respects reduced motion.

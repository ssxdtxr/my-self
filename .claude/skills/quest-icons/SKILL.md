---
name: quest-icons
description: Use the animated clay icon set of «Книжный квест» (states, events, sizes, medals, rarity). Use whenever UI needs an icon, a medal or a rarity badge.
---

# Quest icons

`import { IconPlus, MedalBookworm, RarityBadge, useIconEvent } from '@/shared/ui/quest-icons';`
Full table of metaphors and motion: `src/shared/ui/quest-icons/README.md`; gallery at `/icons.html`.

- Navigation: `IconQuest`, `IconShelf`, `IconAuthors`, `IconAwards`. Actions: `IconPlus`, `IconClose`,
  `IconSearch`, `IconTrash`, `IconCheck`. Game: `IconFlame` (streak), `IconXp`, `IconLevel value={n}`,
  `IconNewAuthor`, `IconStar filled`, `IconPages`, `IconGenre`.
- Achievements: one medal per id — first `MedalFirstPage`, worm `MedalBookworm`, collector `MedalCollector`,
  loyal `MedalLoyal`, marathon `MedalMarathon`, omnivore `MedalOmnivore`, heavy `MedalHeavyweight`,
  streak `MedalStreak`, legend `MedalLegend`; `locked` for locked ones.
- Author rarity: `<RarityBadge tone={author.rarity.tone} />`.
- States come from parents: `.tab:hover`, `button:active`, `.tab.on`, `.award.on` play hover/press/event.
  Fire a one-off event from code with `useIconEvent()` (`ref` on the icon, `play()` after success).
- Size ≥ 32 shows details (`is-lg`). Inactive tab icon: class `is-muted`.
- Icons are decorative (`aria-hidden`): the button or text next to them carries the name.
- Colour is baked in — do not recolour with CSS `color`.

# Game rules (glossary)

Implemented in `ios/ReadingQuest/Core/Mock/Rules.swift` (the mock server's side); the UI only displays them.

- **XP for a book:** 50 + pages / 8 (rounded) + 10 for a 5★ rating. **New author:** +40 XP.
- **Level:** every 400 XP. Titles: Новичок, Книгочей, Библиофил, Хранитель полок, Архивариус, Мудрец, Легенда.
- **Weekly quests** (reset on Monday, `Summary.questsResetAt`): 2 books this week +120 · a new author +80 ·
  a 5★ book +30. Weeks are counted by the book's finish date.
- **XP of a book** (`Book.xp`): everything adding it gave — the book, a new author bonus and the quests it completed.
  Stored when the book is added; seeded books get it as if added in reading order.
- **Streak:** consecutive weeks (Mon–Sun) with at least one finished book; this week counts once it has a book,
  otherwise the streak is measured up to last week.
- **Author rarity** by books read: 1 обычная · 2 редкая · 3 эпическая · 5 легендарная.
- **Achievements (9):** Первая страница (1 book) · Книжный червь (10 books) · Коллекционер (5 authors) ·
  Верный читатель (3 books by one author) · Марафонец (3 000 pages) · Всеядный (4 genres) ·
  Тяжеловес (a 600+ page book) · Без пропусков (4-week streak) · Легенда полки (5 books by one author).

// Game rules: XP, levels, quests, streaks, rarity, achievements (docs/game-rules.md).
// A line-for-line port of ios/ReadingQuest/Core/Mock/Rules.swift; test/parity.test.ts pins both to the same
// reference summaries.

import type { Achievement, AchievementID, AuthorCard, Quest, QuestID, Rarity, RarityTone, Reward, ShelfBook, WeekMark } from "./contracts.ts";
import { addWeeks, weekStart } from "./dates.ts";

export const XP_PER_LEVEL = 400;
export const NEW_AUTHOR_BONUS = 40;
export const LEVEL_TITLES = ["Новичок", "Книгочей", "Библиофил", "Хранитель полок", "Архивариус", "Мудрец", "Легенда"];

const collator = new Intl.Collator("ru");

export interface Progress {
  xp: number;
  level: number;
  levelTitle: string;
  xpIntoLevel: number;
  bookCount: number;
  pages: number;
  genreCount: number;
  authorCount: number;
  authorKeys: Set<string>;
  authors: AuthorCard[];
  achievements: Achievement[];
  quests: Quest[];
  weekStreak: number;
  recentWeeks: WeekMark[];
}

export function bookXP(pages: number, rating: number): number {
  return 50 + Math.round(pages / 8) + (rating === 5 ? 10 : 0);
}

/** Inner whitespace collapsed, ends trimmed. */
export function authorName(name: string): string {
  return name.split(/\s+/u).filter(Boolean).join(" ");
}

export function authorKey(name: string): string {
  return authorName(name).toLowerCase();
}

/** In reading order: by finish date, then as they were added. */
export function readingOrder<T extends { finishedAt: string }>(books: T[]): T[] {
  return books
    .map((book, index) => ({ book, index }))
    .sort((a, b) => (a.book.finishedAt === b.book.finishedAt ? a.index - b.index : a.book.finishedAt < b.book.finishedAt ? -1 : 1))
    .map(({ book }) => book);
}

const QUEST_RULES: { id: QuestID; title: string; goal: number; reward: number; measure: (books: ShelfBook[], fresh: number) => number }[] = [
  { id: "twoBooks", title: "Прочитай 2 книги за неделю", goal: 2, reward: 120, measure: (books) => books.length },
  { id: "newAuthor", title: "Открой нового автора", goal: 1, reward: 80, measure: (_, fresh) => fresh },
  { id: "fiveStars", title: "Поставь книге 5 звёзд", goal: 1, reward: 30, measure: (books) => books.filter((book) => book.rating === 5).length },
];

function weekQuests(books: ShelfBook[], newAuthors: number): Quest[] {
  return QUEST_RULES.map((rule) => {
    const current = rule.measure(books, newAuthors);
    return { id: rule.id, title: rule.title, goal: rule.goal, current, reward: rule.reward, done: current >= rule.goal };
  });
}

/** Weeks in a row with a book, counting back from this week (or the last one if this week is still empty). */
function streak(activeWeeks: Set<string>, thisWeek: string): number {
  let cursor = activeWeeks.has(thisWeek) ? thisWeek : addWeeks(thisWeek, -1);
  let count = 0;
  while (activeWeeks.has(cursor)) {
    count += 1;
    cursor = addWeeks(cursor, -1);
  }
  return count;
}

export function progress(books: ShelfBook[], today: string): Progress {
  const sorted = readingOrder(books);

  // Authors and the week each was first read.
  const firstWeek = new Map<string, string>();
  for (const book of sorted) {
    const key = authorKey(book.author);
    if (!firstWeek.has(key)) firstWeek.set(key, weekStart(book.finishedAt));
  }

  const byWeek = new Map<string, ShelfBook[]>();
  for (const book of sorted) {
    const week = weekStart(book.finishedAt);
    byWeek.set(week, [...(byWeek.get(week) ?? []), book]);
  }
  const questsFor = (week: string) =>
    weekQuests(byWeek.get(week) ?? [], [...firstWeek.values()].filter((first) => first === week).length);

  let questXP = 0;
  for (const week of byWeek.keys()) {
    for (const quest of questsFor(week)) if (quest.done) questXP += quest.reward;
  }
  const xp =
    sorted.reduce((sum, book) => sum + bookXP(book.pages, book.rating), 0) + firstWeek.size * NEW_AUTHOR_BONUS + questXP;

  const thisWeek = weekStart(today);
  const weekStreak = streak(new Set(byWeek.keys()), thisWeek);
  const level = Math.floor(xp / XP_PER_LEVEL) + 1;
  const authors = authorCards(sorted);
  const pages = sorted.reduce((sum, book) => sum + book.pages, 0);
  const genres = new Set(sorted.map((book) => book.genre)).size;

  return {
    xp,
    level,
    levelTitle: LEVEL_TITLES[Math.min(level, LEVEL_TITLES.length) - 1],
    xpIntoLevel: xp % XP_PER_LEVEL,
    bookCount: sorted.length,
    pages,
    genreCount: genres,
    authorCount: firstWeek.size,
    authorKeys: new Set(firstWeek.keys()),
    authors,
    achievements: achievements({
      books: sorted.length,
      authors: firstWeek.size,
      maxPerAuthor: authors[0]?.count ?? 0,
      pages,
      genres,
      longest: Math.max(0, ...sorted.map((book) => book.pages)),
      weekStreak,
    }),
    quests: questsFor(thisWeek),
    weekStreak,
    recentWeeks: Array.from({ length: 8 }, (_, index) => {
      const week = addWeeks(thisWeek, index - 7);
      return { week, active: byWeek.has(week) };
    }),
  };
}

/** Author cards, most books first, then by name. */
function authorCards(books: ShelfBook[]): AuthorCard[] {
  const names = new Map<string, string>();
  const counts = new Map<string, number>();
  for (const book of books) {
    const key = authorKey(book.author);
    if (!names.has(key)) names.set(key, authorName(book.author));
    counts.set(key, (counts.get(key) ?? 0) + 1);
  }
  return [...counts.entries()]
    .map(([key, count]) => ({ key, name: names.get(key) ?? key, count, rarity: rarity(count) }))
    .sort((left, right) => (left.count !== right.count ? right.count - left.count : collator.compare(left.name, right.name)));
}

/** What the reader earns by adding `added` to `before`. */
export function reward(before: ShelfBook[], added: ShelfBook, today: string): Reward {
  const old = progress(before, today);
  const next = progress([...before, added], today);
  const had = new Set(old.achievements.filter((item) => item.unlocked).map((item) => item.id));
  return {
    xp: next.xp - old.xp,
    levelUp: next.level > old.level ? { level: next.level, title: next.levelTitle } : null,
    newAuthor: !old.authorKeys.has(authorKey(added.author)),
    unlocked: next.achievements.filter((item) => item.unlocked && !had.has(item.id)).map((item) => item.name),
  };
}

const RARITIES: { min: number; name: string; tone: RarityTone }[] = [
  { min: 5, name: "Легендарная", tone: "legendary" },
  { min: 3, name: "Эпическая", tone: "epic" },
  { min: 2, name: "Редкая", tone: "rare" },
  { min: 1, name: "Обычная", tone: "common" },
];

/** An author card upgrades at 2, 3 and 5 books. */
export function rarity(count: number): Rarity {
  const current = RARITIES.find((step) => count >= step.min) ?? RARITIES[RARITIES.length - 1];
  const next = [...RARITIES].reverse().find((step) => step.min > count);
  return {
    name: current.name,
    tone: current.tone,
    toNext: next ? next.min - count : 0,
    nextName: next?.name ?? null,
    progress: next ? count / next.min : 1,
  };
}

interface ShelfStats {
  books: number;
  authors: number;
  maxPerAuthor: number;
  pages: number;
  genres: number;
  longest: number;
  weekStreak: number;
}

function achievements(stats: ShelfStats): Achievement[] {
  const rule = (id: AchievementID, name: string, description: string, current: number, goal: number): Achievement => ({
    id,
    name,
    description,
    current,
    goal,
    unlocked: current >= goal,
  });
  return [
    rule("first", "Первая страница", "Добавь первую книгу", stats.books, 1),
    rule("worm", "Книжный червь", "Прочитай 10 книг", stats.books, 10),
    rule("collector", "Коллекционер", "Собери 5 авторов", stats.authors, 5),
    rule("loyal", "Верный читатель", "3 книги одного автора", stats.maxPerAuthor, 3),
    rule("marathon", "Марафонец", "3 000 страниц всего", stats.pages, 3000),
    rule("omnivore", "Всеядный", "Книги 4 разных жанров", stats.genres, 4),
    rule("heavy", "Тяжеловес", "Книга от 600 страниц", stats.longest >= 600 ? 1 : 0, 1),
    rule("streak", "Без пропусков", "4 недели подряд с книгой", stats.weekStreak, 4),
    rule("legend", "Легенда полки", "5 книг одного автора", stats.maxPerAuthor, 5),
  ];
}

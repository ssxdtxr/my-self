/**
 * Game rules: XP, levels, quests, streaks, rarity, achievements. They live in the mock server because the
 * backend owns them; the UI only shows what the API returns. Ported from prototypes/reading-quest.
 */
import type {
  Achievement,
  AchievementId,
  AuthorCard,
  Book,
  Quest,
  QuestId,
  Rarity,
  RarityTone,
  Reward,
} from '../../contracts';

export const XP_PER_LEVEL = 400;
export const NEW_AUTHOR_BONUS = 40;
/** A book as the rules see it: the stored `xp` is their output, not their input. */
export type ShelfBook = Omit<Book, 'xp'>;

const LEVEL_TITLES = ['Новичок', 'Книгочей', 'Библиофил', 'Хранитель полок', 'Архивариус', 'Мудрец', 'Легенда'];

export function bookXp(book: Pick<Book, 'pages' | 'rating'>): number {
  return 50 + Math.round(book.pages / 8) + (book.rating === 5 ? 10 : 0);
}

export function authorKey(name: string): string {
  return name.trim().replace(/\s+/g, ' ').toLowerCase();
}

// ---------- dates ----------

/** Monday after the week that contains `date`: when the weekly quests start over. */
export function nextWeekStart(date: string): string {
  return addWeeks(weekStart(date), 1);
}

export function toISODate(d: Date): string {
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${m}-${day}`;
}

function parseISODate(s: string): Date {
  const [y = 1970, m = 1, d = 1] = s.split('-').map(Number);
  return new Date(y, m - 1, d);
}

/** Monday of the week that contains `date`, as YYYY-MM-DD. */
export function weekStart(date: string): string {
  const d = parseISODate(date);
  const shift = (d.getDay() + 6) % 7;
  d.setDate(d.getDate() - shift);
  return toISODate(d);
}

function addWeeks(week: string, n: number): string {
  const d = parseISODate(week);
  d.setDate(d.getDate() + n * 7);
  return toISODate(d);
}

// ---------- rarity ----------

const RARITIES: { min: number; name: string; tone: RarityTone }[] = [
  { min: 5, name: 'Легендарная', tone: 'legendary' },
  { min: 3, name: 'Эпическая', tone: 'epic' },
  { min: 2, name: 'Редкая', tone: 'rare' },
  { min: 1, name: 'Обычная', tone: 'common' },
];

export function authorRarity(count: number): Rarity {
  const current = RARITIES.find((r) => count >= r.min) ?? { min: 1, name: 'Обычная', tone: 'common' as const };
  const next = [...RARITIES].reverse().find((r) => r.min > count);
  return {
    name: current.name,
    tone: current.tone,
    toNext: next ? next.min - count : 0,
    nextName: next ? next.name : null,
    progress: next ? count / next.min : 1,
  };
}

// ---------- quests ----------

interface QuestRule {
  id: QuestId;
  title: string;
  goal: number;
  reward: number;
  measure: (weekBooks: ShelfBook[], newAuthorsThisWeek: number) => number;
}

const QUEST_RULES: QuestRule[] = [
  { id: 'twoBooks', title: 'Прочитай 2 книги за неделю', goal: 2, reward: 120, measure: (w) => w.length },
  { id: 'newAuthor', title: 'Открой нового автора', goal: 1, reward: 80, measure: (_w, n) => n },
  {
    id: 'fiveStars',
    title: 'Поставь книге 5 звёзд',
    goal: 1,
    reward: 30,
    measure: (w) => w.filter((b) => b.rating === 5).length,
  },
];

// ---------- achievements ----------

// ---------- progress ----------

export interface Progress {
  xp: number;
  level: number;
  levelTitle: string;
  xpIntoLevel: number;
  bookCount: number;
  pages: number;
  genreCount: number;
  authors: AuthorCard[];
  quests: Quest[];
  achievements: Achievement[];
  weekStreak: number;
  /** Last 8 weeks, oldest first: did the reader finish a book that week? */
  recentWeeks: { week: string; active: boolean }[];
}

export function computeProgress(books: ShelfBook[], now: Date = new Date()): Progress {
  const sorted = [...books].sort((a, b) => a.finishedAt.localeCompare(b.finishedAt));

  // Authors, in order of first appearance; first week each author was read.
  const authorMap = new Map<string, { name: string; count: number; firstWeek: string }>();
  for (const b of sorted) {
    const k = authorKey(b.author);
    const entry = authorMap.get(k);
    if (entry) entry.count += 1;
    else authorMap.set(k, { name: b.author.trim().replace(/\s+/g, ' '), count: 1, firstWeek: weekStart(b.finishedAt) });
  }

  // Books by week.
  const byWeek = new Map<string, ShelfBook[]>();
  for (const b of sorted) {
    const w = weekStart(b.finishedAt);
    byWeek.set(w, [...(byWeek.get(w) ?? []), b]);
  }
  const newAuthorsIn = (week: string) => [...authorMap.values()].filter((a) => a.firstWeek === week).length;
  const questsFor = (week: string): Quest[] => {
    const weekBooks = byWeek.get(week) ?? [];
    const fresh = newAuthorsIn(week);
    return QUEST_RULES.map((r) => {
      const current = r.measure(weekBooks, fresh);
      return { id: r.id, title: r.title, goal: r.goal, reward: r.reward, current, done: current >= r.goal };
    });
  };

  let xp = sorted.reduce((s, b) => s + bookXp(b), 0) + authorMap.size * NEW_AUTHOR_BONUS;
  for (const week of byWeek.keys()) {
    for (const q of questsFor(week)) if (q.done) xp += q.reward;
  }

  const thisWeek = weekStart(toISODate(now));
  let cursor = byWeek.has(thisWeek) ? thisWeek : addWeeks(thisWeek, -1);
  let weekStreak = 0;
  while (byWeek.has(cursor)) {
    weekStreak += 1;
    cursor = addWeeks(cursor, -1);
  }
  const recentWeeks = Array.from({ length: 8 }, (_, i) => {
    const week = addWeeks(thisWeek, i - 7);
    return { week, active: byWeek.has(week) };
  });

  const pages = sorted.reduce((s, b) => s + b.pages, 0);
  const genreCount = new Set(sorted.map((b) => b.genre)).size;
  const counts = [...authorMap.values()].map((a) => a.count);
  const maxPerAuthor = counts.length ? Math.max(...counts) : 0;
  const longest = sorted.reduce((m, b) => Math.max(m, b.pages), 0);

  const rules: (Omit<Achievement, 'unlocked' | 'id'> & { id: AchievementId })[] = [
    { id: 'first', name: 'Первая страница', description: 'Добавь первую книгу', current: sorted.length, goal: 1 },
    { id: 'worm', name: 'Книжный червь', description: 'Прочитай 10 книг', current: sorted.length, goal: 10 },
    { id: 'collector', name: 'Коллекционер', description: 'Собери 5 авторов', current: authorMap.size, goal: 5 },
    { id: 'loyal', name: 'Верный читатель', description: '3 книги одного автора', current: maxPerAuthor, goal: 3 },
    { id: 'marathon', name: 'Марафонец', description: '3 000 страниц всего', current: pages, goal: 3000 },
    { id: 'omnivore', name: 'Всеядный', description: 'Книги 4 разных жанров', current: genreCount, goal: 4 },
    { id: 'heavy', name: 'Тяжеловес', description: 'Книга от 600 страниц', current: longest >= 600 ? 1 : 0, goal: 1 },
    { id: 'streak', name: 'Без пропусков', description: '4 недели подряд с книгой', current: weekStreak, goal: 4 },
    { id: 'legend', name: 'Легенда полки', description: '5 книг одного автора', current: maxPerAuthor, goal: 5 },
  ];

  const level = Math.floor(xp / XP_PER_LEVEL) + 1;

  return {
    xp,
    level,
    levelTitle: LEVEL_TITLES[Math.min(level - 1, LEVEL_TITLES.length - 1)] ?? 'Легенда',
    xpIntoLevel: xp % XP_PER_LEVEL,
    bookCount: sorted.length,
    pages,
    genreCount,
    authors: [...authorMap.entries()]
      .map(([key, a]) => ({ key, name: a.name, count: a.count, rarity: authorRarity(a.count) }))
      .sort((a, b) => b.count - a.count || a.name.localeCompare(b.name, 'ru')),
    quests: questsFor(thisWeek),
    achievements: rules.map((r) => ({ ...r, unlocked: r.current >= r.goal })),
    weekStreak,
    recentWeeks,
  };
}

export function previewGain(books: ShelfBook[], draft: ShelfBook, now: Date = new Date()): number {
  return computeProgress([...books, draft], now).xp - computeProgress(books, now).xp;
}

/** What the reader earned by adding `added` to `before`. */
export function rewardFor(before: ShelfBook[], added: ShelfBook, now: Date = new Date()): Reward {
  const a = computeProgress(before, now);
  const b = computeProgress([...before, added], now);
  const had = new Set(a.achievements.filter((x) => x.unlocked).map((x) => x.id));
  return {
    xp: b.xp - a.xp,
    levelUp: b.level > a.level ? { level: b.level, title: b.levelTitle } : null,
    newAuthor: !a.authors.some((x) => x.key === authorKey(added.author)),
    unlocked: b.achievements.filter((x) => x.unlocked && !had.has(x.id)).map((x) => x.name),
  };
}

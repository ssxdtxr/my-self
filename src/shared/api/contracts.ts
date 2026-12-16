/**
 * The API contract between this app and its backend. The mock server in `./mock` implements it today;
 * a real backend must return exactly these shapes (see docs/api.md). Change a type here only together
 * with the mock, docs/api.md and the tests (skill: api-contract).
 */

export const GENRES = ['Фантастика', 'Классика', 'Роман', 'Детектив', 'Нон-фикшн', 'Поэзия'] as const;
export type Genre = (typeof GENRES)[number];

export interface Book {
  id: string;
  title: string;
  author: string;
  pages: number;
  genre: Genre;
  /** 1–5 */
  rating: number;
  /** Local date, YYYY-MM-DD */
  finishedAt: string;
  /** XP the book brought when it was added (book, new author, quests). Set by the server. */
  xp: number;
}

export type NewBook = Omit<Book, 'id' | 'xp'>;

export type RarityTone = 'common' | 'rare' | 'epic' | 'legendary';

export interface Rarity {
  name: string;
  tone: RarityTone;
  /** Books left until the next rarity; 0 at the top. */
  toNext: number;
  nextName: string | null;
  /** 0–1 progress towards the next rarity. */
  progress: number;
}

export interface AuthorCard {
  key: string;
  name: string;
  count: number;
  rarity: Rarity;
}

export type QuestId = 'twoBooks' | 'newAuthor' | 'fiveStars';

export interface Quest {
  id: QuestId;
  title: string;
  goal: number;
  current: number;
  reward: number;
  done: boolean;
}

export type AchievementId =
  'first' | 'worm' | 'collector' | 'loyal' | 'marathon' | 'omnivore' | 'heavy' | 'streak' | 'legend';

export interface Achievement {
  id: AchievementId;
  name: string;
  description: string;
  current: number;
  goal: number;
  unlocked: boolean;
}

export interface WeekMark {
  /** Monday of the week, YYYY-MM-DD */
  week: string;
  active: boolean;
}

/** GET /api/summary — everything the home screen shows. */
export interface Summary {
  xp: number;
  level: number;
  levelTitle: string;
  xpIntoLevel: number;
  xpPerLevel: number;
  bookCount: number;
  authorCount: number;
  pages: number;
  genreCount: number;
  weekStreak: number;
  /** Last 8 weeks, oldest first. */
  recentWeeks: WeekMark[];
  quests: Quest[];
  /** Up to 3 newest books (by finish date), newest first. */
  recentBooks: Book[];
  /** Monday the weekly quests start over, YYYY-MM-DD. */
  questsResetAt: string;
}

export interface Reward {
  xp: number;
  levelUp: { level: number; title: string } | null;
  newAuthor: boolean;
  /** Names of achievements unlocked by this book. */
  unlocked: string[];
}

/** POST /api/books */
export interface AddBookResult {
  book: Book;
  reward: Reward;
}

/** POST /api/books/preview — what the book would give, before saving. */
export interface BookPreview {
  xp: number;
  newAuthor: boolean;
}

/** GET /api/books?query= — newest first. */
export interface BookList {
  items: Book[];
  /** Books on the shelf in total, regardless of the query. */
  total: number;
}

export type ApiErrorCode = 'network' | 'unavailable' | 'validation' | 'not_found' | 'server';

export interface ApiErrorBody {
  code: ApiErrorCode;
  message: string;
}

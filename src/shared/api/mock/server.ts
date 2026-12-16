import { GENRES, type Book, type NewBook } from '../contracts';
import { abortError, ApiError } from '../errors';
import type { CallOptions, Operation, QuestApi } from '../types';
import { DEFAULT_MOCK_CONFIG, type MockConfig } from './config';
import { computeProgress, nextWeekStart, rewardFor, toISODate, XP_PER_LEVEL, type ShelfBook } from './engine/rules';
import { SCENARIOS, seedBooks } from './scenarios';

type Store = Pick<Storage, 'getItem' | 'setItem' | 'removeItem'>;

export interface MockDeps {
  /** "Today" for streaks and quests. */
  now?: () => Date;
  /** Where `persist` keeps the shelf; null turns persistence off. */
  storage?: Store | null;
  /** Id for a new book. */
  newId?: () => string;
}

export const MOCK_STORAGE_PREFIX = 'reading-quest:mock:';

function browserStorage(): Store | null {
  try {
    return typeof localStorage === 'undefined' ? null : localStorage;
  } catch {
    return null;
  }
}

function wait(ms: number, signal?: AbortSignal): Promise<void> {
  if (signal?.aborted) return Promise.reject(abortError());
  if (ms <= 0) return Promise.resolve();
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      signal?.removeEventListener('abort', onAbort);
      resolve();
    }, ms);
    const onAbort = () => {
      clearTimeout(timer);
      reject(abortError());
    };
    signal?.addEventListener('abort', onAbort, { once: true });
  });
}

const FAILURE_TEXT = {
  network: 'Нет соединения с сервером',
  unavailable: 'Сервер временно недоступен',
  server: 'Ошибка на сервере',
} as const;

function validate(input: NewBook, today: string): string | null {
  if (!input.title.trim()) return 'Укажи название книги';
  if (!input.author.trim()) return 'Укажи автора';
  if (!Number.isInteger(input.pages) || input.pages < 1 || input.pages > 10000) return 'Страниц: от 1 до 10 000';
  if (!GENRES.includes(input.genre)) return 'Неизвестный жанр';
  if (!Number.isInteger(input.rating) || input.rating < 1 || input.rating > 5) return 'Оценка: от 1 до 5';
  if (!/^\d{4}-\d{2}-\d{2}$/.test(input.finishedAt)) return 'Дата в формате ГГГГ-ММ-ДД';
  if (input.finishedAt > today) return 'Дата не может быть в будущем';
  return null;
}

/** A saved book; shelves saved before XP was stored have no `xp`. */
function isSavedBook(value: unknown): value is ShelfBook & { xp?: number } {
  if (typeof value !== 'object' || value === null) return false;
  const b = value as Record<string, unknown>;
  return (
    typeof b.id === 'string' &&
    typeof b.title === 'string' &&
    typeof b.author === 'string' &&
    typeof b.pages === 'number' &&
    typeof b.rating === 'number' &&
    typeof b.finishedAt === 'string' &&
    (b.xp === undefined || typeof b.xp === 'number') &&
    GENRES.some((g) => g === b.genre)
  );
}

function clean(input: NewBook): NewBook {
  return { ...input, title: input.title.trim(), author: input.author.trim().replace(/\s+/g, ' ') };
}

/** Give each book the XP it would have brought when added in reading order. */
function withXp(shelf: ShelfBook[], now: Date): Book[] {
  const order = shelf
    .map((b, i) => ({ b, i }))
    .sort((x, y) => x.b.finishedAt.localeCompare(y.b.finishedAt) || x.i - y.i);
  const xp = new Map<string, number>();
  const before: ShelfBook[] = [];
  for (const { b } of order) {
    xp.set(b.id, rewardFor(before, b, now).xp);
    before.push(b);
  }
  return shelf.map((b) => ({ ...b, xp: xp.get(b.id) ?? 0 }));
}

function newestFirst(books: Book[]): Book[] {
  return books
    .map((b, i) => ({ b, i }))
    .sort((x, y) => y.b.finishedAt.localeCompare(x.b.finishedAt) || y.i - x.i)
    .map(({ b }) => b);
}

/**
 * An in-browser fake of the backend. Same contract as the real API (QuestApi), with delays,
 * failures and seed data controlled by MockConfig.
 */
export function createMockApi(config: MockConfig = DEFAULT_MOCK_CONFIG, deps: MockDeps = {}): QuestApi {
  const now = deps.now ?? (() => new Date());
  const storage = config.persist ? (deps.storage === undefined ? browserStorage() : deps.storage) : null;
  const key = MOCK_STORAGE_PREFIX + config.scenario;
  let counter = 0;
  const newId = deps.newId ?? (() => `book-${Date.now().toString(36)}-${(counter += 1)}`);

  let books: Book[] = load();

  function load(): Book[] {
    try {
      const raw = storage?.getItem(key);
      if (raw) {
        const parsed: unknown = JSON.parse(raw);
        if (Array.isArray(parsed) && parsed.every(isSavedBook)) {
          const saved = parsed as (ShelfBook & { xp?: number })[];
          return saved.every((b): b is Book => b.xp !== undefined) ? saved : withXp(saved, now());
        }
      }
    } catch {
      // A broken saved shelf falls back to the scenario's seed.
    }
    return withXp(seedBooks(config.scenario, now()), now());
  }

  function save() {
    try {
      storage?.setItem(key, JSON.stringify(books));
    } catch {
      // Persistence is a convenience of the mock; the in-memory shelf still works.
    }
  }

  async function call<T>(op: Operation, options: CallOptions | undefined, run: () => T): Promise<T> {
    await wait(config.latency, options?.signal);
    if (config.fail.has(op)) throw new ApiError(config.failWith, FAILURE_TEXT[config.failWith]);
    return structuredClone(run());
  }

  return {
    getSummary: (options) =>
      call('getSummary', options, () => {
        const p = computeProgress(books, now());
        return {
          xp: p.xp,
          level: p.level,
          levelTitle: p.levelTitle,
          xpIntoLevel: p.xpIntoLevel,
          xpPerLevel: XP_PER_LEVEL,
          bookCount: p.bookCount,
          authorCount: p.authors.length,
          pages: p.pages,
          genreCount: p.genreCount,
          weekStreak: p.weekStreak,
          recentWeeks: p.recentWeeks,
          quests: p.quests,
          recentBooks: newestFirst(books).slice(0, 3),
          questsResetAt: nextWeekStart(toISODate(now())),
        };
      }),

    listBooks: (params, options) =>
      call('listBooks', options, () => {
        const q = params?.query?.trim().toLowerCase() ?? '';
        const items = newestFirst(books).filter(
          (b) => !q || b.title.toLowerCase().includes(q) || b.author.toLowerCase().includes(q),
        );
        return { items, total: books.length };
      }),

    previewBook: (input, options) =>
      call('previewBook', options, () => {
        const draft: ShelfBook = { ...clean(input), id: 'preview' };
        const reward = rewardFor(books, draft, now());
        return { xp: reward.xp, newAuthor: reward.newAuthor };
      }),

    addBook: (input, options) =>
      call('addBook', options, () => {
        const problem = validate(input, toISODate(now()));
        if (problem) throw new ApiError('validation', problem);
        const entry: ShelfBook = { ...clean(input), id: newId() };
        const reward = rewardFor(books, entry, now());
        const book: Book = { ...entry, xp: reward.xp };
        books = [...books, book];
        save();
        return { book, reward };
      }),

    deleteBook: (id, options) =>
      call('deleteBook', options, () => {
        if (!books.some((b) => b.id === id)) throw new ApiError('not_found', 'Книга уже удалена');
        books = books.filter((b) => b.id !== id);
        save();
      }),

    listAuthors: (options) => call('listAuthors', options, () => computeProgress(books, now()).authors),

    listAchievements: (options) => call('listAchievements', options, () => computeProgress(books, now()).achievements),
  };
}

/** Forget every scenario's saved shelf (dev panel "reset"). */
export function resetMockStorage(storage: Store | null = browserStorage()) {
  if (!storage) return;
  for (const s of SCENARIOS) storage.removeItem(MOCK_STORAGE_PREFIX + s);
}

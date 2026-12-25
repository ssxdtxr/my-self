// The book operations of docs/api.md for one reader, over any `BookStore`. Mirrors MockQuestServer.swift.

import { randomUUID } from "node:crypto";
import { APIError, GENRES, type AuthorCard, type Achievement, type Book, type BookPreview, type NewBook, type Reward, type ShelfBook, type Summary } from "./contracts.ts";
import { isDate, nextWeekStart } from "./dates.ts";
import { authorName, progress, readingOrder, reward, XP_PER_LEVEL } from "./rules.ts";
import { seedBooks } from "./scenarios.ts";
import type { BookStore } from "./store.ts";

export class Shelf {
  private store: BookStore;
  private reader: string;
  private today: string;
  private newID: () => string;

  constructor(store: BookStore, reader: string, today: string, newID: () => string = () => `book-${randomUUID()}`) {
    this.store = store;
    this.reader = reader;
    this.today = today;
    this.newID = newID;
  }

  private books(): Book[] {
    return this.store.list(this.reader);
  }

  summary(): Summary {
    const books = this.books();
    const result = progress(books, this.today);
    return {
      xp: result.xp,
      level: result.level,
      levelTitle: result.levelTitle,
      xpIntoLevel: result.xpIntoLevel,
      xpPerLevel: XP_PER_LEVEL,
      bookCount: result.bookCount,
      authorCount: result.authorCount,
      pages: result.pages,
      genreCount: result.genreCount,
      weekStreak: result.weekStreak,
      recentWeeks: result.recentWeeks,
      quests: result.quests,
      recentBooks: newestFirst(books).slice(0, 3),
      questsResetAt: nextWeekStart(this.today),
    };
  }

  /** Replaces all the reader's books with the example shelf. */
  loadExample(): Summary {
    this.store.replace(this.reader, withXP(seedBooks("demo", this.today, "example"), this.today));
    return this.summary();
  }

  listBooks(query: string | undefined): { items: Book[]; total: number } {
    const books = this.books();
    const needle = (query ?? "").trim().toLowerCase();
    const items = newestFirst(books).filter(
      (book) => !needle || book.title.toLowerCase().includes(needle) || book.author.toLowerCase().includes(needle),
    );
    return { items, total: books.length };
  }

  previewBook(input: unknown): BookPreview {
    const draft = { ...clean(shape(input)), id: "preview" };
    const result = reward(this.books(), draft, this.today);
    return { xp: result.xp, newAuthor: result.newAuthor };
  }

  addBook(input: unknown): { book: Book; reward: Reward } {
    const book = validate(input, this.today);
    const entry: ShelfBook = { ...clean(book), id: this.newID() };
    const earned = reward(this.books(), entry, this.today);
    const saved: Book = { ...entry, xp: earned.xp };
    this.store.add(this.reader, saved);
    return { book: saved, reward: earned };
  }

  deleteBook(id: string): void {
    if (!this.store.remove(this.reader, id)) throw new APIError("not_found", "Книга уже удалена");
  }

  listAuthors(): AuthorCard[] {
    return progress(this.books(), this.today).authors;
  }

  listAchievements(): Achievement[] {
    return progress(this.books(), this.today).achievements;
  }
}

/** Gives each book the XP it would have brought when added in reading order. */
export function withXP(shelf: ShelfBook[], today: string): Book[] {
  const xp = new Map<string, number>();
  const before: ShelfBook[] = [];
  for (const book of readingOrder(shelf)) {
    xp.set(book.id, reward(before, book, today).xp);
    before.push(book);
  }
  return shelf.map((book) => ({ ...book, xp: xp.get(book.id) ?? 0 }));
}

function newestFirst(books: Book[]): Book[] {
  return readingOrder(books).reverse();
}

/** Title and author trimmed, inner spaces of the author collapsed. */
function clean(book: NewBook): NewBook {
  return { ...book, title: book.title.trim(), author: authorName(book.author) };
}

/** A draft for the preview: whatever came, with safe defaults, so the XP can be worked out. */
function shape(input: unknown): NewBook {
  const raw = (typeof input === "object" && input !== null ? input : {}) as Record<string, unknown>;
  return {
    title: typeof raw.title === "string" ? raw.title : "",
    author: typeof raw.author === "string" ? raw.author : "",
    pages: typeof raw.pages === "number" && Number.isFinite(raw.pages) ? raw.pages : 0,
    genre: (GENRES as readonly unknown[]).includes(raw.genre) ? (raw.genre as NewBook["genre"]) : "Роман",
    rating: typeof raw.rating === "number" && Number.isFinite(raw.rating) ? raw.rating : 0,
    finishedAt: typeof raw.finishedAt === "string" ? raw.finishedAt : "",
  };
}

/** The first bad field, in the order of docs/api.md. */
export function validate(input: unknown, today: string): NewBook {
  const raw = (typeof input === "object" && input !== null ? input : {}) as Record<string, unknown>;
  const fail = (message: string): never => {
    throw new APIError("validation", message);
  };
  if (typeof raw.title !== "string" || !raw.title.trim()) fail("Укажи название книги");
  if (typeof raw.author !== "string" || !raw.author.trim()) fail("Укажи автора");
  if (typeof raw.pages !== "number" || !Number.isInteger(raw.pages) || raw.pages < 1 || raw.pages > 10_000) {
    fail("Страниц: от 1 до 10 000");
  }
  if (!(GENRES as readonly unknown[]).includes(raw.genre)) fail("Неизвестный жанр");
  if (typeof raw.rating !== "number" || !Number.isInteger(raw.rating) || raw.rating < 1 || raw.rating > 5) {
    fail("Оценка: от 1 до 5");
  }
  if (typeof raw.finishedAt !== "string" || !isDate(raw.finishedAt)) fail("Дата в формате ГГГГ-ММ-ДД");
  if ((raw.finishedAt as string) > today) fail("Дата не может быть в будущем");
  return shape(raw);
}

// Where each reader's books live. `MemoryStore` for tests; the SQLite store is in sqlite-store.ts.

import type { Book } from "./contracts.ts";

export interface BookStore {
  /** The reader's books in the order they were added. */
  list(reader: string): Book[];
  add(reader: string, book: Book): void;
  /** False if there was no such book. */
  remove(reader: string, id: string): boolean;
  replace(reader: string, books: Book[]): void;
}

export class MemoryStore implements BookStore {
  private shelves = new Map<string, Book[]>();

  list(reader: string): Book[] {
    return [...(this.shelves.get(reader) ?? [])];
  }

  add(reader: string, book: Book): void {
    this.shelves.set(reader, [...this.list(reader), book]);
  }

  remove(reader: string, id: string): boolean {
    const books = this.list(reader);
    const left = books.filter((book) => book.id !== id);
    this.shelves.set(reader, left);
    return left.length !== books.length;
  }

  replace(reader: string, books: Book[]): void {
    this.shelves.set(reader, [...books]);
  }
}

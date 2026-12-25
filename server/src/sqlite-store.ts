// Books in SQLite, in the order they were added. The reader is the `readers.id`, as a string.

import type { DatabaseSync } from "node:sqlite";
import type { Book, Genre } from "./contracts.ts";
import type { BookStore } from "./store.ts";

interface Row {
  id: string;
  title: string;
  author: string;
  pages: number;
  genre: string;
  rating: number;
  finished_at: string;
  xp: number;
}

export class SQLiteStore implements BookStore {
  private db: DatabaseSync;

  constructor(db: DatabaseSync) {
    this.db = db;
  }

  list(reader: string): Book[] {
    const rows = this.db
      .prepare("SELECT id, title, author, pages, genre, rating, finished_at, xp FROM books WHERE reader_id = ? ORDER BY seq")
      .all(Number(reader)) as unknown as Row[];
    return rows.map((row) => ({
      id: row.id,
      title: row.title,
      author: row.author,
      pages: row.pages,
      genre: row.genre as Genre,
      rating: row.rating,
      finishedAt: row.finished_at,
      xp: row.xp,
    }));
  }

  add(reader: string, book: Book): void {
    this.db
      .prepare(
        "INSERT INTO books (reader_id, id, title, author, pages, genre, rating, finished_at, xp) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
      )
      .run(Number(reader), book.id, book.title, book.author, book.pages, book.genre, book.rating, book.finishedAt, book.xp);
  }

  remove(reader: string, id: string): boolean {
    return Number(this.db.prepare("DELETE FROM books WHERE reader_id = ? AND id = ?").run(Number(reader), id).changes) > 0;
  }

  replace(reader: string, books: Book[]): void {
    this.db.exec("BEGIN");
    try {
      this.db.prepare("DELETE FROM books WHERE reader_id = ?").run(Number(reader));
      for (const book of books) this.add(reader, book);
      this.db.exec("COMMIT");
    } catch (error) {
      this.db.exec("ROLLBACK");
      throw error;
    }
  }
}

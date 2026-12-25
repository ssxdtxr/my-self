// The SQLite file: readers, their tokens and books. `node:sqlite` needs no packages.

import { mkdirSync } from "node:fs";
import { dirname } from "node:path";
import { DatabaseSync } from "node:sqlite";

export function openDatabase(path: string): DatabaseSync {
  if (path !== ":memory:") mkdirSync(dirname(path), { recursive: true });
  const db = new DatabaseSync(path);
  db.exec(`
    PRAGMA journal_mode = WAL;
    PRAGMA foreign_keys = ON;
    CREATE TABLE IF NOT EXISTS readers (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      -- The name in lower case: names are unique whatever the case, Cyrillic included.
      name_key TEXT NOT NULL UNIQUE,
      password TEXT NOT NULL,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    CREATE TABLE IF NOT EXISTS tokens (
      hash TEXT PRIMARY KEY,
      reader_id INTEGER NOT NULL REFERENCES readers(id) ON DELETE CASCADE,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    CREATE TABLE IF NOT EXISTS books (
      seq INTEGER PRIMARY KEY AUTOINCREMENT,
      reader_id INTEGER NOT NULL REFERENCES readers(id) ON DELETE CASCADE,
      id TEXT NOT NULL,
      title TEXT NOT NULL,
      author TEXT NOT NULL,
      pages INTEGER NOT NULL,
      genre TEXT NOT NULL,
      rating INTEGER NOT NULL,
      finished_at TEXT NOT NULL,
      xp INTEGER NOT NULL,
      UNIQUE (reader_id, id)
    );
  `);
  return db;
}

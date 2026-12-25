// Readers sign up and sign in with a name and a password. The password is kept as a salted scrypt hash, a session
// as the SHA-256 of a random token; five failed sign-ins in a row lock the name for a minute.

import { createHash, randomBytes, scryptSync, timingSafeEqual } from "node:crypto";
import type { IncomingMessage, ServerResponse } from "node:http";
import type { DatabaseSync } from "node:sqlite";
import { APIError } from "./contracts.ts";
import { readJSON, sendEmpty, sendJSON } from "./http.ts";

const NAME = /^[\p{L}\p{N}_-]{3,32}$/u;
const MAX_FAILS = 5;
const LOCK_MS = 60_000;
const UNAUTHORIZED = "Войди в аккаунт заново";

interface Session {
  token: string;
  name: string;
}

export class Accounts {
  private db: DatabaseSync;
  private now: () => number;
  private fails = new Map<string, { count: number; until: number }>();

  constructor(db: DatabaseSync, now: () => number = Date.now) {
    this.db = db;
    this.now = now;
  }

  register(input: unknown): Session {
    const { name, password } = credentials(input);
    if (!NAME.test(name)) throw new APIError("validation", "Имя: от 3 до 32 символов — буквы, цифры, _ и -");
    if (password.length < 8) throw new APIError("validation", "Пароль: не короче 8 символов");
    if (this.db.prepare("SELECT 1 FROM readers WHERE name_key = ?").get(name.toLowerCase())) {
      throw new APIError("validation", "Это имя уже занято");
    }
    const result = this.db
      .prepare("INSERT INTO readers (name, name_key, password) VALUES (?, ?, ?)")
      .run(name, name.toLowerCase(), hashPassword(password));
    return { token: this.issue(Number(result.lastInsertRowid)), name };
  }

  login(input: unknown): Session {
    const { name, password } = credentials(input);
    const key = name.toLowerCase();
    const lock = this.fails.get(key);
    if (lock && lock.until > this.now()) throw new APIError("unavailable", "Слишком много попыток. Подожди минуту");

    const reader = this.db.prepare("SELECT id, name, password FROM readers WHERE name_key = ?").get(key) as
      | { id: number; name: string; password: string }
      | undefined;
    // Unknown names cost a hash too, so timing does not tell which names exist.
    const ok = checkPassword(password, reader?.password ?? DUMMY_HASH) && reader !== undefined;
    if (!ok || !reader) {
      const lockOver = lock !== undefined && lock.until !== 0 && lock.until <= this.now();
      const count = (lockOver ? 0 : (lock?.count ?? 0)) + 1;
      this.fails.set(key, { count, until: count >= MAX_FAILS ? this.now() + LOCK_MS : 0 });
      throw new APIError("unauthorized", "Неверное имя или пароль");
    }
    this.fails.delete(key);
    return { token: this.issue(reader.id), name: reader.name };
  }

  logout(request: IncomingMessage): void {
    const token = bearer(request);
    if (token) this.db.prepare("DELETE FROM tokens WHERE hash = ?").run(sha256(token));
  }

  /** The reader id of a request's token; `unauthorized` without a valid one. */
  authenticate(request: IncomingMessage): string {
    const token = bearer(request);
    const row = token
      ? (this.db.prepare("SELECT reader_id FROM tokens WHERE hash = ?").get(sha256(token)) as { reader_id: number } | undefined)
      : undefined;
    if (!row) throw new APIError("unauthorized", UNAUTHORIZED);
    return String(row.reader_id);
  }

  me(request: IncomingMessage): { name: string } {
    const id = this.authenticate(request);
    const row = this.db.prepare("SELECT name FROM readers WHERE id = ?").get(Number(id)) as { name: string } | undefined;
    if (!row) throw new APIError("unauthorized", UNAUTHORIZED);
    return { name: row.name };
  }

  /** The `/api/auth/*` routes. */
  async route(request: IncomingMessage, response: ServerResponse, path: string): Promise<boolean> {
    const route = `${request.method} ${path}`;
    switch (route) {
      case "POST /api/auth/register":
        sendJSON(response, 201, this.register(await readJSON(request)));
        return true;
      case "POST /api/auth/login":
        sendJSON(response, 200, this.login(await readJSON(request)));
        return true;
      case "POST /api/auth/logout":
        this.logout(request);
        sendEmpty(response);
        return true;
      case "GET /api/auth/me":
        sendJSON(response, 200, this.me(request));
        return true;
      default:
        return false;
    }
  }

  private issue(readerID: number): string {
    const token = randomBytes(32).toString("base64url");
    this.db.prepare("INSERT INTO tokens (hash, reader_id) VALUES (?, ?)").run(sha256(token), readerID);
    return token;
  }
}

function credentials(input: unknown): { name: string; password: string } {
  const raw = (typeof input === "object" && input !== null ? input : {}) as Record<string, unknown>;
  return {
    name: typeof raw.name === "string" ? raw.name.trim() : "",
    password: typeof raw.password === "string" ? raw.password : "",
  };
}

function bearer(request: IncomingMessage): string | undefined {
  const match = /^Bearer\s+(\S+)$/i.exec(request.headers.authorization ?? "");
  return match?.[1];
}

function sha256(text: string): string {
  return createHash("sha256").update(text).digest("hex");
}

export function hashPassword(password: string): string {
  const salt = randomBytes(16);
  return `scrypt$${salt.toString("hex")}$${scryptSync(password, salt, 64).toString("hex")}`;
}

function checkPassword(password: string, stored: string): boolean {
  const [scheme, salt, hash] = stored.split("$");
  if (scheme !== "scrypt" || !salt || !hash) return false;
  const expected = Buffer.from(hash, "hex");
  const actual = scryptSync(password, Buffer.from(salt, "hex"), expected.length);
  return timingSafeEqual(actual, expected);
}

const DUMMY_HASH = hashPassword("not a real password");

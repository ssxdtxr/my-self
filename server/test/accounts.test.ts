import assert from "node:assert/strict";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, test } from "node:test";
import { Accounts } from "../src/accounts.ts";
import { createApp } from "../src/app.ts";
import { openDatabase } from "../src/database.ts";
import { SQLiteStore } from "../src/sqlite-store.ts";
import { listen, TODAY } from "./helpers.ts";
import { MemoryStore } from "../src/store.ts";

const folder = mkdtempSync(join(tmpdir(), "quest-"));
after(() => rmSync(folder, { recursive: true, force: true }));

/** The real server over a SQLite file, with a clock the test moves. */
async function server(file = join(folder, `${Math.random()}.db`)) {
  const db = openDatabase(file);
  const clock = { now: Date.parse(`${TODAY}T12:00:00Z`) };
  const accounts = new Accounts(db, () => clock.now);
  const app = createApp({
    store: new SQLiteStore(db),
    authenticate: (request) => accounts.authenticate(request),
    extra: (request, response, path) => accounts.route(request, response, path),
    now: () => new Date(clock.now),
  });
  const client = await listen(app, new MemoryStore());
  after(() => db.close());
  return { ...client, clock, file };
}

const auth = (token: string) => ({ authorization: `Bearer ${token}` });
const book = { title: "Дюна", author: "Фрэнк Герберт", pages: 688, genre: "Фантастика", rating: 5, finishedAt: TODAY };

test("signs up, signs in, knows who you are, signs out", async () => {
  const api = await server();
  const created = await api.request("POST", "/api/auth/register", { name: "lena", password: "secret-123" });
  assert.equal(created.status, 201);
  assert.equal(created.body.name, "lena");
  assert.match(created.body.token, /^[\w-]{43}$/);

  const login = await api.request("POST", "/api/auth/login", { name: "LENA", password: "secret-123" });
  assert.equal(login.status, 200);
  assert.equal(login.body.name, "lena", "the name as registered");
  assert.deepEqual((await api.request("GET", "/api/auth/me", undefined, auth(login.body.token))).body, { name: "lena" });

  assert.equal((await api.request("POST", "/api/auth/logout", undefined, auth(login.body.token))).status, 204);
  const gone = await api.request("GET", "/api/summary", undefined, auth(login.body.token));
  assert.equal(gone.status, 401);
  assert.deepEqual(gone.body, { code: "unauthorized", message: "Войди в аккаунт заново" });
  assert.equal((await api.request("GET", "/api/summary", undefined, auth(created.body.token))).status, 200, "other sessions live on");
});

test("sign-up validation", async () => {
  const api = await server();
  const cases: [Record<string, unknown>, string][] = [
    [{ name: "ab", password: "secret-123" }, "Имя: от 3 до 32 символов — буквы, цифры, _ и -"],
    [{ name: "лена смирнова", password: "secret-123" }, "Имя: от 3 до 32 символов — буквы, цифры, _ и -"],
    [{ name: "лена", password: "short" }, "Пароль: не короче 8 символов"],
  ];
  for (const [body, message] of cases) {
    assert.deepEqual((await api.request("POST", "/api/auth/register", body)).body, { code: "validation", message });
  }
  await api.request("POST", "/api/auth/register", { name: "Лена", password: "secret-123" });
  assert.deepEqual((await api.request("POST", "/api/auth/register", { name: "лена", password: "another-123" })).body, {
    code: "validation",
    message: "Это имя уже занято",
  });
});

test("a wrong password, an unknown name, and the lock after five", async () => {
  const api = await server();
  await api.request("POST", "/api/auth/register", { name: "lena", password: "secret-123" });
  const wrong = await api.request("POST", "/api/auth/login", { name: "lena", password: "nope-nope" });
  assert.equal(wrong.status, 401);
  assert.equal(wrong.body.message, "Неверное имя или пароль");
  assert.equal((await api.request("POST", "/api/auth/login", { name: "nobody", password: "secret-123" })).body.message, "Неверное имя или пароль");

  for (let attempt = 2; attempt <= 5; attempt += 1) await api.request("POST", "/api/auth/login", { name: "lena", password: "nope-nope" });
  const locked = await api.request("POST", "/api/auth/login", { name: "lena", password: "secret-123" });
  assert.equal(locked.status, 503);
  assert.deepEqual(locked.body, { code: "unavailable", message: "Слишком много попыток. Подожди минуту" });

  api.clock.now += 61_000;
  assert.equal((await api.request("POST", "/api/auth/login", { name: "lena", password: "secret-123" })).status, 200);
});

test("every book operation needs a token; health does not", async () => {
  const api = await server();
  for (const [method, path] of [["GET", "/api/summary"], ["GET", "/api/books"], ["POST", "/api/books"], ["DELETE", "/api/books/x"], ["GET", "/api/auth/me"]]) {
    const result = await api.request(method, path, method === "POST" ? book : undefined, { authorization: "Bearer forged" });
    assert.equal(result.status, 401, `${method} ${path}`);
  }
  assert.equal((await api.request("GET", "/api/health")).status, 200);
});

test("each reader has their own shelf, kept across restarts", async () => {
  const file = join(folder, "restart.db");
  const first = await server(file);
  const lena = (await first.request("POST", "/api/auth/register", { name: "lena", password: "secret-123" })).body.token;
  const ivan = (await first.request("POST", "/api/auth/register", { name: "ivan", password: "secret-123" })).body.token;
  await first.request("POST", "/api/books", book, auth(lena));
  await first.request("POST", "/api/example", undefined, auth(ivan));
  assert.equal((await first.request("GET", "/api/books", undefined, auth(lena))).body.total, 1);
  assert.equal((await first.request("GET", "/api/books", undefined, auth(ivan))).body.total, 9);

  const second = await server(file);
  const shelf = await second.request("GET", "/api/books", undefined, auth(lena));
  assert.equal(shelf.body.total, 1);
  assert.equal(shelf.body.items[0].title, "Дюна");
  assert.equal((await second.request("DELETE", `/api/books/${shelf.body.items[0].id}`, undefined, auth(ivan))).status, 404, "not ivan's book");
});

test("the database keeps hashes, not passwords or tokens", async () => {
  const api = await server();
  const { token } = (await api.request("POST", "/api/auth/register", { name: "lena", password: "secret-123" })).body;
  const db = openDatabase(api.file);
  const reader = db.prepare("SELECT password FROM readers").get() as { password: string };
  const tokens = db.prepare("SELECT hash FROM tokens").all() as { hash: string }[];
  db.close();
  assert.match(reader.password, /^scrypt\$[0-9a-f]{32}\$[0-9a-f]{128}$/);
  assert.ok(!reader.password.includes("secret-123"));
  assert.ok(tokens.every((row) => row.hash !== token && /^[0-9a-f]{64}$/.test(row.hash)));
});

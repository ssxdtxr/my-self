import assert from "node:assert/strict";
import { test } from "node:test";
import { readerToday } from "../src/dates.ts";
import { serve } from "./helpers.ts";

const dune = { title: "  Дюна ", author: " Фрэнк   Герберт ", pages: 688, genre: "Фантастика", rating: 5, finishedAt: "2026-12-16" };

test("lists books newest first, searches title and author, total ignores the query", async () => {
  const client = await serve();
  const all = await client.request("GET", "/api/books");
  assert.equal(all.body.total, 9);
  assert.equal(all.body.items[0].title, "Мастер и Маргарита");
  const lem = await client.request("GET", `/api/books?query=${encodeURIComponent(" ЛЕМ ")}`);
  assert.deepEqual(lem.body.items.map((book: any) => book.title), ["Непобедимый", "Солярис"]);
  assert.equal(lem.body.total, 9);
});

test("previews a book without saving it", async () => {
  const client = await serve();
  const preview = await client.request("POST", "/api/books/preview", dune);
  // The book, 5★, a new author and the «2 books this week» quest (Мастер и Маргарита is this week too).
  assert.deepEqual(preview.body, { xp: 50 + 86 + 10 + 40 + 120, newAuthor: true });
  assert.equal(client.store.list("reader").length, 9);
  const draft = await client.request("POST", "/api/books/preview", { title: "", pages: 0 });
  assert.equal(draft.status, 200, "a half-filled draft still previews");
});

test("adds a book with its reward, cleaned up", async () => {
  const client = await serve("empty");
  const added = await client.request("POST", "/api/books", dune);
  assert.equal(added.status, 201);
  assert.equal(added.body.book.id, "new");
  assert.equal(added.body.book.title, "Дюна");
  assert.equal(added.body.book.author, "Фрэнк Герберт");
  assert.deepEqual(added.body.reward.unlocked, ["Первая страница", "Тяжеловес"]);
  assert.equal(added.body.reward.newAuthor, true);
  assert.equal(added.body.book.xp, added.body.reward.xp);
  assert.equal(added.body.reward.levelUp, null);
  assert.equal((await client.request("GET", "/api/summary")).body.bookCount, 1);
});

test("validates in the contract's order", async () => {
  const client = await serve("empty");
  const cases: [Record<string, unknown>, string][] = [
    [{ ...dune, title: " " }, "Укажи название книги"],
    [{ ...dune, author: "" }, "Укажи автора"],
    [{ ...dune, pages: 0 }, "Страниц: от 1 до 10 000"],
    [{ ...dune, pages: 10_001 }, "Страниц: от 1 до 10 000"],
    [{ ...dune, genre: "Комикс" }, "Неизвестный жанр"],
    [{ ...dune, rating: 6 }, "Оценка: от 1 до 5"],
    [{ ...dune, finishedAt: "16.12.2026" }, "Дата в формате ГГГГ-ММ-ДД"],
    [{ ...dune, finishedAt: "2026-12-17" }, "Дата не может быть в будущем"],
    [{ title: "", author: "", pages: 0 }, "Укажи название книги"],
  ];
  for (const [book, message] of cases) {
    const result = await client.request("POST", "/api/books", book);
    assert.equal(result.status, 400);
    assert.deepEqual(result.body, { code: "validation", message });
  }
  const broken = await client.request("POST", "/api/books", "{not json");
  assert.equal(broken.body.code, "validation");
  assert.equal(client.store.list("reader").length, 0);
});

test("deletes a book once", async () => {
  const client = await serve();
  assert.equal((await client.request("DELETE", "/api/books/demo-1")).status, 204);
  const again = await client.request("DELETE", "/api/books/demo-1");
  assert.equal(again.status, 404);
  assert.deepEqual(again.body, { code: "not_found", message: "Книга уже удалена" });
  assert.equal((await client.request("GET", "/api/books")).body.total, 8);
});

test("authors: most books first, then by name, with rarity", async () => {
  const client = await serve();
  const authors = (await client.request("GET", "/api/authors")).body;
  assert.deepEqual(
    authors.map((card: any) => [card.name, card.count, card.rarity.tone]),
    [
      ["Аркадий и Борис Стругацкие", 3, "epic"],
      ["Станислав Лем", 2, "rare"],
      ["Габриэль Гарсиа Маркес", 1, "common"],
      ["Михаил Булгаков", 1, "common"],
      ["Урсула Ле Гуин", 1, "common"],
      ["Фёдор Достоевский", 1, "common"],
    ],
  );
  assert.deepEqual(authors[0].rarity, { name: "Эпическая", tone: "epic", toNext: 2, nextName: "Легендарная", progress: 0.6 });
});

test("achievements: all nine in order", async () => {
  const client = await serve();
  const list = (await client.request("GET", "/api/achievements")).body;
  assert.equal(list.length, 9);
  assert.equal(list.filter((item: any) => item.unlocked).length, 6);
  assert.deepEqual(list[1], { id: "worm", name: "Книжный червь", description: "Прочитай 10 книг", current: 9, goal: 10, unlocked: false });
});

test("loads the example shelf over whatever was there", async () => {
  const client = await serve("newbie");
  const summary = await client.request("POST", "/api/example");
  assert.equal(summary.body.bookCount, 9);
  assert.equal(summary.body.xp, 1758);
  const ids = (await client.request("GET", "/api/books")).body.items.map((book: any) => book.id);
  assert.ok(ids.every((id: string) => /^example-\d$/.test(id)));
});

test("unknown paths are not_found", async () => {
  const client = await serve();
  const result = await client.request("GET", "/api/nothing");
  assert.equal(result.status, 404);
  assert.equal(result.body.code, "not_found");
  assert.deepEqual((await client.request("GET", "/api/health")).body, { ok: true });
});

test("the reader's day is trusted within a day of the server's", () => {
  assert.equal(readerToday("2026-12-17", "2026-12-16"), "2026-12-17");
  assert.equal(readerToday("2026-12-15", "2026-12-16"), "2026-12-15");
  assert.equal(readerToday("2026-12-18", "2026-12-16"), "2026-12-16");
  assert.equal(readerToday("завтра", "2026-12-16"), "2026-12-16");
  assert.equal(readerToday(undefined, "2026-12-16"), "2026-12-16");
});

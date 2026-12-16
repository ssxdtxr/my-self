import { describe, expect, it } from 'vitest';
import type { NewBook } from '../contracts';
import { ApiError } from '../errors';
import { DEFAULT_MOCK_CONFIG, type MockConfig } from './config';
import { createMockApi } from './server';

const NOW = new Date(2026, 11, 16); // Wednesday
const config = (over: Partial<MockConfig> = {}): MockConfig => ({
  ...DEFAULT_MOCK_CONFIG,
  latency: 0,
  persist: false,
  ...over,
});
const api = (over: Partial<MockConfig> = {}) => createMockApi(config(over), { now: () => NOW, newId: () => 'new' });

const DUNE: NewBook = {
  title: ' Дюна ',
  author: 'Фрэнк  Герберт',
  pages: 688,
  genre: 'Фантастика',
  rating: 4,
  finishedAt: '2026-12-15',
};

describe('mock API', () => {
  it('demo scenario: a live 9-week streak and a full shelf', async () => {
    const s = await api().getSummary();
    expect(s.bookCount).toBe(9);
    expect(s.weekStreak).toBe(9);
    expect(s.recentWeeks).toHaveLength(8);
    expect(s.recentWeeks.every((w) => w.active)).toBe(true);
    expect(s.xpPerLevel).toBe(400);
  });

  it('empty scenario has nothing to show', async () => {
    const a = api({ scenario: 'empty' });
    expect((await a.getSummary()).bookCount).toBe(0);
    expect(await a.listBooks()).toEqual({ items: [], total: 0 });
    expect(await a.listAuthors()).toEqual([]);
  });

  it('streak-lost scenario: books exist, the streak is gone', async () => {
    const s = await api({ scenario: 'streak-lost' }).getSummary();
    expect(s.bookCount).toBe(9);
    expect(s.weekStreak).toBe(0);
  });

  it('legend scenario unlocks every achievement', async () => {
    const list = await api({ scenario: 'legend' }).listAchievements();
    expect(list.every((a) => a.unlocked)).toBe(true);
  });

  it('lists books newest first and searches title and author', async () => {
    const a = api();
    const all = await a.listBooks();
    expect(all.items[0]?.title).toBe('Мастер и Маргарита');
    const lem = await a.listBooks({ query: 'лем' });
    expect(lem.items.map((b) => b.title)).toEqual(['Непобедимый', 'Солярис']);
    expect(lem.total).toBe(9);
  });

  it('adds a book: trims input, returns the reward, the shelf grows', async () => {
    const a = api();
    const preview = await a.previewBook(DUNE);
    const { book, reward } = await a.addBook(DUNE);
    expect(book).toMatchObject({ id: 'new', title: 'Дюна', author: 'Фрэнк Герберт' });
    expect(reward.newAuthor).toBe(true);
    expect(reward.xp).toBe(preview.xp);
    expect((await a.getSummary()).bookCount).toBe(10);
  });

  it('rejects an invalid book with a validation error', async () => {
    await expect(api().addBook({ ...DUNE, title: '  ' })).rejects.toMatchObject({ code: 'validation' });
    await expect(api().addBook({ ...DUNE, finishedAt: '2027-01-01' })).rejects.toMatchObject({ code: 'validation' });
  });

  it('deletes a book; a second delete is not_found', async () => {
    const a = api();
    await a.deleteBook('demo-1');
    expect((await a.listBooks()).total).toBe(8);
    await expect(a.deleteBook('demo-1')).rejects.toMatchObject({ code: 'not_found' });
  });

  it('fails the configured operations only', async () => {
    const a = api({ fail: new Set(['addBook']), failWith: 'network' });
    await expect(a.addBook(DUNE)).rejects.toBeInstanceOf(ApiError);
    await expect(a.addBook(DUNE)).rejects.toMatchObject({ code: 'network' });
    await expect(a.getSummary()).resolves.toBeDefined();
  });

  it('honours AbortSignal', async () => {
    const controller = new AbortController();
    const pending = createMockApi(config({ latency: 1000 }), { now: () => NOW }).getSummary({
      signal: controller.signal,
    });
    controller.abort();
    await expect(pending).rejects.toMatchObject({ name: 'AbortError' });
  });

  it('persists the shelf per scenario when asked', async () => {
    const memory = new Map<string, string>();
    const storage = {
      getItem: (k: string) => memory.get(k) ?? null,
      setItem: (k: string, v: string) => void memory.set(k, v),
      removeItem: (k: string) => void memory.delete(k),
    };
    const deps = { now: () => NOW, newId: () => 'new', storage };
    await createMockApi(config({ persist: true, scenario: 'empty' }), deps).addBook(DUNE);
    const again = createMockApi(config({ persist: true, scenario: 'empty' }), deps);
    expect((await again.listBooks()).total).toBe(1);
  });

  it('returns copies, so callers cannot change the server state', async () => {
    const a = api();
    const first = await a.listBooks();
    first.items.length = 0;
    expect((await a.listBooks()).items).toHaveLength(9);
  });
});

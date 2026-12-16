import { describe, expect, it } from 'vitest';
import type { Book } from '../../contracts';
import { authorRarity, bookXp, computeProgress, previewGain, weekStart } from './rules';

const book = (over: Partial<Book> = {}): Book => ({
  id: Math.random().toString(36).slice(2),
  title: 'Солярис',
  author: 'Станислав Лем',
  pages: 240,
  genre: 'Фантастика',
  rating: 4,
  finishedAt: '2026-12-15',
  ...over,
});

// Tuesday
const NOW = new Date(2026, 11, 15);

describe('bookXp', () => {
  it('gives 50 base plus one point per 8 pages', () => {
    expect(bookXp(book({ pages: 240, rating: 4 }))).toBe(80);
  });

  it('adds a bonus for a five-star book', () => {
    expect(bookXp(book({ pages: 240, rating: 5 }))).toBe(90);
  });
});

describe('weekStart', () => {
  it('returns the Monday of the week', () => {
    expect(weekStart('2026-12-15')).toBe('2026-12-14');
    expect(weekStart('2026-12-20')).toBe('2026-12-14');
    expect(weekStart('2026-12-14')).toBe('2026-12-14');
  });
});

describe('computeProgress', () => {
  it('starts an empty shelf at level 1 with nothing unlocked', () => {
    const p = computeProgress([], NOW);
    expect(p.xp).toBe(0);
    expect(p.level).toBe(1);
    expect(p.levelTitle).toBe('Новичок');
    expect(p.achievements.every((a) => !a.unlocked)).toBe(true);
  });

  it('awards a bonus once per distinct author, ignoring case and spaces', () => {
    const one = computeProgress([book({ finishedAt: '2026-11-02' })], NOW);
    const two = computeProgress(
      [book({ finishedAt: '2026-11-02' }), book({ author: ' станислав лем ', finishedAt: '2026-11-03' })],
      NOW,
    );
    expect(one.authors).toHaveLength(1);
    expect(two.authors).toHaveLength(1);
    expect(two.authors[0]?.count).toBe(2);
  });

  it('completes this week’s quests from books finished this week', () => {
    const p = computeProgress(
      [book({ rating: 5, finishedAt: '2026-12-14' }), book({ author: 'Урсула Ле Гуин', finishedAt: '2026-12-15' })],
      NOW,
    );
    const byId = Object.fromEntries(p.quests.map((q) => [q.id, q]));
    expect(byId.twoBooks?.done).toBe(true);
    expect(byId.newAuthor?.done).toBe(true);
    expect(byId.fiveStars?.done).toBe(true);
  });

  it('does not count an author first read in an earlier week as new', () => {
    const p = computeProgress([book({ finishedAt: '2026-10-01' }), book({ finishedAt: '2026-12-15' })], NOW);
    expect(p.quests.find((q) => q.id === 'newAuthor')?.done).toBe(false);
  });

  it('keeps XP for quests completed in past weeks', () => {
    const books = [book({ rating: 5, finishedAt: '2026-11-03' })];
    const p = computeProgress(books, NOW);
    // 90 book + 40 new author + 80 new-author quest + 30 five-star quest
    expect(p.xp).toBe(240);
  });

  it('counts a weekly streak that survives an empty current week', () => {
    const books = [
      book({ finishedAt: '2026-11-25' }),
      book({ finishedAt: '2026-12-02' }),
      book({ finishedAt: '2026-12-09' }),
    ];
    expect(computeProgress(books, NOW).weekStreak).toBe(3);
    expect(computeProgress([book({ finishedAt: '2026-11-25' })], NOW).weekStreak).toBe(0);
  });

  it('unlocks achievements by thresholds', () => {
    const books = Array.from({ length: 10 }, (_, i) =>
      book({ author: 'Аркадий и Борис Стругацкие', finishedAt: `2026-10-${String(i + 1).padStart(2, '0')}` }),
    );
    const p = computeProgress(books, NOW);
    const unlocked = p.achievements.filter((a) => a.unlocked).map((a) => a.id);
    expect(unlocked).toEqual(expect.arrayContaining(['first', 'worm', 'loyal', 'legend']));
    expect(unlocked).not.toContain('collector');
  });
});

describe('authorRarity', () => {
  it('upgrades the card at 2, 3 and 5 books', () => {
    expect(authorRarity(1).name).toBe('Обычная');
    expect(authorRarity(2).name).toBe('Редкая');
    expect(authorRarity(3).name).toBe('Эпическая');
    expect(authorRarity(5).name).toBe('Легендарная');
  });

  it('says how many books remain to the next rarity', () => {
    expect(authorRarity(3).toNext).toBe(2);
    expect(authorRarity(5).toNext).toBe(0);
  });
});

describe('previewGain', () => {
  it('equals the XP difference after adding the book', () => {
    const shelf = [book({ finishedAt: '2026-11-02' })];
    const draft = book({ author: 'Фрэнк Герберт', pages: 688, rating: 5 });
    expect(previewGain(shelf, draft, NOW)).toBe(
      computeProgress([...shelf, draft], NOW).xp - computeProgress(shelf, NOW).xp,
    );
  });
});

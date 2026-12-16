import { describe, expect, it } from 'vitest';
import {
  daysUntil,
  formatCompact,
  formatDayMonth,
  formatDayMonthLong,
  formatNumber,
  formatToday,
  plural,
} from './format';

const BOOKS = ['книга', 'книги', 'книг'] as const;

describe('format', () => {
  it.each([
    [0, 'книг'],
    [1, 'книга'],
    [2, 'книги'],
    [5, 'книг'],
    [11, 'книг'],
    [12, 'книг'],
    [21, 'книга'],
    [22, 'книги'],
    [111, 'книг'],
    [3120, 'книг'],
  ])('plural(%i) → %s', (n, word) => expect(plural(n, BOOKS)).toBe(word));

  it('groups thousands with a non-breaking space', () => {
    expect(formatNumber(1758)).toBe('1 758');
    expect(formatNumber(1234567)).toBe('1 234 567');
    expect(formatNumber(42)).toBe('42');
  });

  it('shortens thousands', () => {
    expect(formatCompact(999)).toBe('999');
    expect(formatCompact(3120)).toBe('3,1k');
    expect(formatCompact(3199)).toBe('3,1k');
    expect(formatCompact(2000)).toBe('2k');
  });

  it('formats dates in Russian', () => {
    expect(formatToday(new Date(2026, 11, 16))).toBe('Среда, 16 декабря');
    expect(formatDayMonth('2026-10-26')).toBe('26.10');
    expect(formatDayMonth('2026-12-07')).toBe('7.12');
    expect(formatDayMonthLong('2026-10-26')).toBe('26 октября');
  });

  it('counts whole days to a date, across a DST change too', () => {
    expect(daysUntil('2026-12-21', new Date(2026, 11, 16, 23, 30))).toBe(5);
    expect(daysUntil('2026-12-21', new Date(2026, 11, 20))).toBe(1);
    expect(daysUntil('2026-03-30', new Date(2026, 2, 27))).toBe(3);
  });
});

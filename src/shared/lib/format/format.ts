/** Russian plural: plural(5, ['книга', 'книги', 'книг']) → 'книг'. */
export function plural(n: number, [one, few, many]: readonly [string, string, string]): string {
  const abs = Math.abs(Math.trunc(n));
  const mod10 = abs % 10;
  const mod100 = abs % 100;
  if (mod10 === 1 && mod100 !== 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

/** 1758 → '1 758' (non-breaking space). */
export function formatNumber(n: number): string {
  return String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ' ');
}

/** 3120 → '3,1k'; below a thousand as is. */
export function formatCompact(n: number): string {
  if (n < 1000) return String(n);
  return `${(Math.floor(n / 100) / 10).toFixed(1).replace('.', ',').replace(',0', '')}k`;
}

function parseISODate(s: string): Date {
  const [y = 1970, m = 1, d = 1] = s.split('-').map(Number);
  return new Date(y, m - 1, d);
}

/** 'Среда, 16 декабря' */
export function formatToday(date: Date): string {
  const s = date.toLocaleDateString('ru-RU', { weekday: 'long', day: 'numeric', month: 'long' });
  return s.charAt(0).toUpperCase() + s.slice(1);
}

/** '2026-10-26' → '26.10' */
export function formatDayMonth(iso: string): string {
  const d = parseISODate(iso);
  return `${d.getDate()}.${String(d.getMonth() + 1).padStart(2, '0')}`;
}

/** '2026-10-26' → '26 октября' */
export function formatDayMonthLong(iso: string): string {
  return parseISODate(iso).toLocaleDateString('ru-RU', { day: 'numeric', month: 'long' });
}

/** Whole days from `today` to the date `iso` (YYYY-MM-DD); 0 if it is today. */
export function daysUntil(iso: string, today: Date): number {
  const from = new Date(today.getFullYear(), today.getMonth(), today.getDate());
  return Math.round((parseISODate(iso).getTime() - from.getTime()) / 86_400_000);
}

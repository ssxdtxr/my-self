// Local calendar dates as YYYY-MM-DD strings, as the API keeps them. Weeks start on Monday.
// The calendar math runs in UTC so that a date string never shifts with the server's time zone.

const DAY = 86_400_000;

function parse(date: string): number | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(date);
  if (!match) return null;
  const [year, month, day] = [Number(match[1]), Number(match[2]), Number(match[3])];
  const time = Date.UTC(year, month - 1, day);
  const back = new Date(time);
  if (back.getUTCFullYear() !== year || back.getUTCMonth() !== month - 1 || back.getUTCDate() !== day) return null;
  return time;
}

function format(time: number): string {
  return new Date(time).toISOString().slice(0, 10);
}

/** Strictly YYYY-MM-DD and a real day. */
export function isDate(date: string): boolean {
  return parse(date) !== null;
}

export function addDays(date: string, days: number): string {
  const time = parse(date);
  return time === null ? date : format(time + days * DAY);
}

/** Monday of the week that contains `date`. */
export function weekStart(date: string): string {
  const time = parse(date);
  if (time === null) return date;
  const weekday = new Date(time).getUTCDay(); // 0 = Sunday
  return format(time - ((weekday + 6) % 7) * DAY);
}

export function addWeeks(week: string, weeks: number): string {
  return addDays(week, weeks * 7);
}

/** Monday after the week of `date`: when the weekly quests start over. */
export function nextWeekStart(date: string): string {
  return addWeeks(weekStart(date), 1);
}

/** Today in UTC. */
export function utcToday(now: Date = new Date()): string {
  return format(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

/** The reader's day from `X-Local-Date` when it is within a day of the server's, otherwise the server's. */
export function readerToday(header: string | undefined, serverToday: string): string {
  if (!header || !isDate(header)) return serverToday;
  const gap = Math.abs(((parse(header) ?? 0) - (parse(serverToday) ?? 0)) / DAY);
  return gap <= 1 ? header : serverToday;
}

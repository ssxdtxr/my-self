import type { Summary } from '@/shared/api';
import { formatCompact, plural } from '@/shared/lib/format';
import { CountUp } from '@/shared/ui/count-up';

export function StatsRow({ bookCount, authorCount, pages }: Pick<Summary, 'bookCount' | 'authorCount' | 'pages'>) {
  const stats = [
    { value: bookCount, format: String, label: plural(bookCount, ['книга', 'книги', 'книг']) },
    { value: authorCount, format: String, label: plural(authorCount, ['автор', 'автора', 'авторов']) },
    {
      value: pages,
      format: formatCompact,
      // "3,1k" reads as "3,1 тысячи", so the word agrees with the thousands: always "страниц".
      label: pages >= 1000 ? 'страниц' : plural(pages, ['страница', 'страницы', 'страниц']),
    },
  ];
  return (
    <ul aria-label="Итоги" className="grid grid-cols-3 gap-2.5">
      {stats.map((s) => (
        <li key={s.label} className="glass rounded-[20px] px-3 py-3.5">
          <p className="font-display text-[22px] font-bold">
            <CountUp value={s.value} format={s.format} />
          </p>
          <p className="text-muted mt-0.5 text-xs">{s.label}</p>
        </li>
      ))}
    </ul>
  );
}

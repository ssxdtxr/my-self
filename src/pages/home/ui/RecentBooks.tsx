import { BookCover } from '@/entities/book';
import type { Book } from '@/shared/api';

export function RecentBooks({ books }: { books: Book[] }) {
  if (books.length === 0) return null;
  return (
    <section aria-labelledby="home-recent" className="flex flex-col gap-3">
      <h2 id="home-recent" className="font-display mx-1 mt-2 text-base font-bold">
        Последние трофеи
      </h2>
      <ul className="flex flex-col gap-3">
        {books.map((b) => (
          <li key={b.id} className="glass flex items-center gap-3.5 rounded-[20px] p-3">
            <BookCover book={b} />
            <div className="min-w-0 flex-1">
              <p className="truncate text-[15px] font-semibold">{b.title}</p>
              <p className="text-muted mt-0.5 text-[13px]">{b.author}</p>
            </div>
            <p className="text-amber-ink flex-none rounded-[10px] bg-[#ffaa3c]/16 px-[9px] py-[5px] text-xs font-bold">
              <span aria-hidden="true">+{b.xp}</span>
              <span className="sr-only">+{b.xp} опыта</span>
            </p>
          </li>
        ))}
      </ul>
    </section>
  );
}

import type { Book, Genre } from '@/shared/api';

const COVERS: Record<Genre, string> = {
  Фантастика: 'linear-gradient(160deg,#6d5bff,#1fa89c)',
  Классика: 'linear-gradient(160deg,#e2703f,#a8285c)',
  Роман: 'linear-gradient(160deg,#d99a1e,#b4472a)',
  Детектив: 'linear-gradient(160deg,#4a5a8f,#1b1433)',
  'Нон-фикшн': 'linear-gradient(160deg,#22b585,#1c7c9c)',
  Поэзия: 'linear-gradient(160deg,#ff6b8b,#7c5cff)',
};

const SIZES = {
  sm: 'h-[58px] w-[42px] rounded-[7px] text-base shadow-[inset_3px_0_0_rgb(0_0_0/0.25)]',
  md: 'h-[76px] w-[54px] rounded-lg text-[22px] shadow-[inset_4px_0_0_rgb(0_0_0/0.2),0_6px_14px_rgb(60_40_130/0.2)]',
};

/** A generated cover: the genre's colour and the title's first letter. Decorative. */
export function BookCover({ book, size = 'sm' }: { book: Pick<Book, 'title' | 'genre'>; size?: keyof typeof SIZES }) {
  return (
    <div
      aria-hidden="true"
      className={`font-display flex flex-none items-center justify-center font-bold text-white ${SIZES[size]}`}
      style={{ background: COVERS[book.genre] }}
    >
      {book.title.trim().charAt(0).toUpperCase()}
    </div>
  );
}

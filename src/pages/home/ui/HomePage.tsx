import { useQuery } from '@tanstack/react-query';
import { queryKeys, useApi } from '@/shared/api';
import { IconFlame, IconLevel } from '@/shared/ui/quest-icons';

/**
 * Walking skeleton: proves the wiring (mock API → TanStack Query → UI states).
 * The real home screen from the canvas replaces this in the first ticket.
 */
export function HomePage() {
  const api = useApi();
  const summary = useQuery({ queryKey: queryKeys.summary(), queryFn: ({ signal }) => api.getSummary({ signal }) });

  return (
    <main className="mx-auto flex min-h-dvh max-w-md flex-col gap-4 px-4 pt-14 pb-32">
      <h1 className="font-display text-3xl font-bold">Книжный квест</h1>

      {summary.isPending && (
        <p role="status" className="text-muted">
          Загружаем полку…
        </p>
      )}

      {summary.isError && (
        <div role="alert" className="glass rounded-3xl p-5">
          <p className="font-semibold">Не удалось загрузить данные</p>
          <p className="text-muted text-sm">{summary.error.message}</p>
          <button
            type="button"
            className="mt-3 rounded-full bg-ink px-4 py-2 text-sm font-semibold text-white"
            onClick={() => void summary.refetch()}
          >
            Повторить
          </button>
        </div>
      )}

      {summary.isSuccess && summary.data.bookCount === 0 && (
        <p className="glass rounded-3xl p-5">Полка пуста — добавь первую книгу.</p>
      )}

      {summary.isSuccess && summary.data.bookCount > 0 && (
        <section className="glass flex items-center gap-4 rounded-3xl p-5" aria-label="Прогресс">
          <IconLevel size={56} value={summary.data.level} />
          <div className="flex-1">
            <p className="text-muted text-xs font-semibold tracking-wider uppercase">Уровень {summary.data.level}</p>
            <p className="font-display text-xl font-bold">{summary.data.levelTitle}</p>
            <p className="text-muted mt-1 flex items-center gap-1 text-sm">
              <IconFlame size={18} /> Серия: {summary.data.weekStreak} нед.
            </p>
          </div>
        </section>
      )}
    </main>
  );
}

import { isApiError } from '@/shared/api';
import { EmptyState } from '@/shared/ui/empty-state';

interface Props {
  error: unknown;
  retrying: boolean;
  onRetry: () => void;
}

/** The summary did not load: what happened in plain words and one way forward. */
export function HomeLoadError({ error, retrying, onRetry }: Props) {
  const offline = isApiError(error) && error.code === 'network';
  return (
    <div role="alert" className="flex min-h-[70dvh] flex-col justify-center">
      <EmptyState
        art="broken"
        title="Не удалось загрузить прогресс"
        actions={
          <button type="button" className="btn-cta" onClick={onRetry} disabled={retrying} aria-busy={retrying}>
            {retrying ? 'Загружаем…' : 'Повторить'}
          </button>
        }
        hint="Книги и опыт никуда не делись — они хранятся на сервере."
      >
        {offline ? 'Нет связи. Проверь интернет.' : 'Сервер не ответил. Попробуй ещё раз.'}
      </EmptyState>
    </div>
  );
}

/** A refresh failed but the last loaded progress is still on screen: say so quietly, offer a retry. */
export function HomeRefreshError({ retrying, onRetry }: Omit<Props, 'error'>) {
  return (
    <div role="alert" className="glass flex items-center gap-3 rounded-[20px] px-4 py-3">
      <p className="min-w-0 flex-1 text-[13px]">
        <strong className="font-semibold">Не удалось обновить прогресс.</strong>{' '}
        <span className="text-muted">Показаны последние данные.</span>
      </p>
      <button
        type="button"
        className="text-violet flex-none text-[13px] font-bold disabled:opacity-60"
        onClick={onRetry}
        disabled={retrying}
        aria-busy={retrying}
      >
        {retrying ? 'Обновляем…' : 'Повторить'}
      </button>
    </div>
  );
}

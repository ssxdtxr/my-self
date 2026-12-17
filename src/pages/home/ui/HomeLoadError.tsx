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

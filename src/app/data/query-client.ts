import { QueryClient } from '@tanstack/react-query';
import { isApiError } from '@/shared/api';

export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 30_000,
        refetchOnWindowFocus: false,
        // Validation and not_found will not fix themselves; transport errors get one more try.
        retry: (count, error) => count < 1 && !(isApiError(error) && ['validation', 'not_found'].includes(error.code)),
      },
    },
  });
}

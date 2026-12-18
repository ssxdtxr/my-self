import { QueryClient } from '@tanstack/react-query';
import { isApiError } from '@/shared/api';

export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 30_000,
        // Never pause offline: the in-browser mock works without a network, and a real request should
        // fail with the "network" error the screens explain instead of waiting forever.
        networkMode: 'always',
        refetchOnWindowFocus: false,
        // Validation and not_found will not fix themselves; transport errors get one more try.
        retry: (count, error) => count < 1 && !(isApiError(error) && ['validation', 'not_found'].includes(error.code)),
      },
      mutations: { networkMode: 'always' },
    },
  });
}

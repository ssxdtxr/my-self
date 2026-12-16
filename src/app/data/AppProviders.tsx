import { QueryClientProvider } from '@tanstack/react-query';
import { useState, type ReactNode } from 'react';
import { ApiProvider, type QuestApi } from '@/shared/api';
import { createQueryClient } from './query-client';

export function AppProviders({ api, children }: { api: QuestApi; children: ReactNode }) {
  const [client] = useState(createQueryClient);
  return (
    <ApiProvider api={api}>
      <QueryClientProvider client={client}>{children}</QueryClientProvider>
    </ApiProvider>
  );
}

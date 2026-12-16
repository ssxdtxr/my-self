import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, type RenderOptions } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ReactElement } from 'react';
import { ApiProvider, createMockApi, DEFAULT_MOCK_CONFIG, type MockConfig, type QuestApi } from '@/shared/api';

/** Fixed "today" for tests: Wednesday 16 December 2026. */
export const TEST_NOW = new Date(2026, 11, 16);

export function testApi(config: Partial<MockConfig> = {}): QuestApi {
  return createMockApi({ ...DEFAULT_MOCK_CONFIG, latency: 0, persist: false, ...config }, { now: () => TEST_NOW });
}

/** Render a page or widget with a mock API and a fresh query cache; returns a userEvent instance too. */
export function renderWithApi(
  ui: ReactElement,
  { api = testApi(), ...options }: { api?: QuestApi } & RenderOptions = {},
) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const user = userEvent.setup();
  const result = render(
    <ApiProvider api={api}>
      <QueryClientProvider client={client}>{ui}</QueryClientProvider>
    </ApiProvider>,
    options,
  );
  return { ...result, user, api, client };
}

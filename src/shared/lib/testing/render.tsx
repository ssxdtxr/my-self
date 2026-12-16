import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { createMemoryHistory, createRootRoute, createRouter, RouterProvider } from '@tanstack/react-router';
import { render, type RenderOptions } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import type { ReactElement } from 'react';
import { ApiProvider, createMockApi, DEFAULT_MOCK_CONFIG, type MockConfig, type QuestApi } from '@/shared/api';

/** "Today" in tests: Wednesday 16 December 2026 (vitest.setup.ts freezes Date to it). */
export const TEST_NOW = new Date(2026, 11, 16);

/** A mock API without latency or persistence; its "now" follows the (frozen) system date. */
export function testApi(config: Partial<MockConfig> = {}): QuestApi {
  return createMockApi({ ...DEFAULT_MOCK_CONFIG, latency: 0, persist: false, ...config }, { now: () => new Date() });
}

/** Mount `ui` as the only route of a router, so links inside it work. */
function inRouter(ui: ReactElement, url: string) {
  const router = createRouter({
    routeTree: createRootRoute({ component: () => ui }),
    history: createMemoryHistory({ initialEntries: [url] }),
  });
  return <RouterProvider router={router} />;
}

/**
 * Render a page or widget with a mock API and a fresh query cache; returns a userEvent instance too.
 * Pass `route` when the UI contains router links.
 */
export function renderWithApi(
  ui: ReactElement,
  { api = testApi(), route, ...options }: { api?: QuestApi; route?: string } & RenderOptions = {},
) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const user = userEvent.setup();
  const result = render(
    <ApiProvider api={api}>
      <QueryClientProvider client={client}>{route ? inRouter(ui, route) : ui}</QueryClientProvider>
    </ApiProvider>,
    options,
  );
  return { ...result, user, api, client };
}

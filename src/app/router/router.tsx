import {
  createRootRoute,
  createRoute,
  createRouter,
  retainSearchParams,
  type RouterHistory,
} from '@tanstack/react-router';
import { HomePage } from '@/pages/home';
import { ComingSoonPage, NotFoundPage } from '@/pages/placeholder';
import { MOCK_SEARCH_PARAMS, type MockSearchParam } from '@/shared/api';
import { IconAuthors, IconAwards, IconPlus, IconShelf } from '@/shared/ui/quest-icons';
import { AppLayout } from '../layout/AppLayout';

/** Only the mock parameters live in the URL; they stay put on every navigation. */
type AppSearch = Partial<Record<MockSearchParam, string>>;

function validateSearch(search: Record<string, unknown>): AppSearch {
  const out: AppSearch = {};
  for (const key of MOCK_SEARCH_PARAMS) {
    const value = search[key];
    if (typeof value === 'string') out[key] = value;
  }
  return out;
}

/** Plain query strings (`?latency=0`), not TanStack's JSON-encoded values. */
function parseSearch(search: string): Record<string, unknown> {
  return Object.fromEntries(new URLSearchParams(search));
}

function stringifySearch(search: Record<string, unknown>): string {
  const q = new URLSearchParams();
  for (const [key, value] of Object.entries(search)) {
    if (typeof value === 'string' || typeof value === 'number') q.set(key, String(value));
  }
  const s = q.toString();
  return s ? `?${s}` : '';
}

const rootRoute = createRootRoute({
  component: AppLayout,
  notFoundComponent: NotFoundPage,
  validateSearch,
  search: { middlewares: [retainSearchParams(true)] },
});

const routes = [
  createRoute({ getParentRoute: () => rootRoute, path: '/', component: HomePage }),
  createRoute({
    getParentRoute: () => rootRoute,
    path: '/shelf',
    component: () => <ComingSoonPage title="Полка" icon={IconShelf} />,
  }),
  createRoute({
    getParentRoute: () => rootRoute,
    path: '/authors',
    component: () => <ComingSoonPage title="Авторы" icon={IconAuthors} />,
  }),
  createRoute({
    getParentRoute: () => rootRoute,
    path: '/awards',
    component: () => <ComingSoonPage title="Награды" icon={IconAwards} />,
  }),
  createRoute({
    getParentRoute: () => rootRoute,
    path: '/add',
    component: () => <ComingSoonPage title="Новая книга" icon={IconPlus} />,
  }),
] as const;

const routeTree = rootRoute.addChildren(routes);

/** The app router; tests pass a memory history. */
export function createAppRouter({ history }: { history?: RouterHistory } = {}) {
  return createRouter({ routeTree, history, parseSearch, stringifySearch });
}

declare module '@tanstack/react-router' {
  interface Register {
    router: ReturnType<typeof createAppRouter>;
  }
}

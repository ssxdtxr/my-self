import type { ReactNode } from 'react';
import { ApiContext } from './context';
import type { QuestApi } from './types';

/** Gives the tree an API client: the app passes the configured one, tests pass a mock with latency 0. */
export function ApiProvider({ api, children }: { api: QuestApi; children: ReactNode }) {
  return <ApiContext.Provider value={api}>{children}</ApiContext.Provider>;
}

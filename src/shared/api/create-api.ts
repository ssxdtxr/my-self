import { createMockApi, parseMockConfig } from './mock';
import type { QuestApi } from './types';

export type ApiMode = 'mock' | 'http';

/** The client for this build: VITE_API_MODE=mock (default) or http. */
export function createApi(
  mode: string = import.meta.env.VITE_API_MODE ?? 'mock',
  search = window.location.search,
): QuestApi {
  if (mode === 'mock') return createMockApi(parseMockConfig(search));
  throw new Error(`VITE_API_MODE=${mode}: only the mock API exists so far (see docs/api.md)`);
}

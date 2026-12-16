import { OPERATIONS, type Operation } from '../types';
import { SCENARIOS, type Scenario } from './scenarios';

/** How the mock server behaves. Read from the page URL, so any state is one link away. */
export interface MockConfig {
  scenario: Scenario;
  /** Delay of every call, ms. */
  latency: number;
  /** Calls that fail with `failWith`. */
  fail: ReadonlySet<Operation>;
  failWith: 'network' | 'unavailable' | 'server';
  /** Keep changes in localStorage between reloads. */
  persist: boolean;
}

export const DEFAULT_MOCK_CONFIG: MockConfig = {
  scenario: 'demo',
  latency: 450,
  fail: new Set(),
  failWith: 'unavailable',
  persist: true,
};

/** URL parameters that configure the mock; the router keeps them across navigation. */
export const MOCK_SEARCH_PARAMS = ['scenario', 'latency', 'fail', 'failWith', 'persist'] as const;
export type MockSearchParam = (typeof MOCK_SEARCH_PARAMS)[number];

const FAILURES = ['network', 'unavailable', 'server'] as const;

/**
 * `?scenario=empty&latency=0&fail=addBook,getSummary&failWith=network&persist=0`
 * `fail=all` breaks every call. Unknown values fall back to the defaults.
 */
export function parseMockConfig(search: string): MockConfig {
  const q = new URLSearchParams(search);
  const scenario = q.get('scenario');
  const latency = Number(q.get('latency'));
  const failWith = q.get('failWith');
  const fail = (q.get('fail') ?? '')
    .split(',')
    .map((s) => s.trim())
    .flatMap((s): Operation[] => (s === 'all' ? OPERATIONS : OPERATIONS.filter((o) => o === s)));
  return {
    scenario: SCENARIOS.find((s) => s === scenario) ?? DEFAULT_MOCK_CONFIG.scenario,
    latency: q.has('latency') && Number.isFinite(latency) && latency >= 0 ? latency : DEFAULT_MOCK_CONFIG.latency,
    fail: new Set(fail),
    failWith: FAILURES.find((f) => f === failWith) ?? DEFAULT_MOCK_CONFIG.failWith,
    persist: q.get('persist') !== '0',
  };
}

export function mockConfigToSearch(config: MockConfig): string {
  const q = new URLSearchParams();
  q.set('scenario', config.scenario);
  q.set('latency', String(config.latency));
  if (config.fail.size) q.set('fail', [...config.fail].join(','));
  if (config.failWith !== DEFAULT_MOCK_CONFIG.failWith) q.set('failWith', config.failWith);
  if (!config.persist) q.set('persist', '0');
  return `?${q.toString()}`;
}

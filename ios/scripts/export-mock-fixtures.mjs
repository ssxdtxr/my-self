// Runs the web mock server (src/shared/api/mock) and saves what it returns as JSON fixtures, so the Swift port of
// the game rules is checked against the same numbers. Run from the repository root:
// `node ios/scripts/export-mock-fixtures.mjs` (or `make fixtures` in ios/).
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { build } from 'rolldown';

const root = resolve(import.meta.dirname, '../..');
const out = join(root, 'ios/ReadingQuestTests/Fixtures');

// Inside node_modules so the bundle resolves dependencies from the repository.
mkdirSync(join(root, 'node_modules/.cache'), { recursive: true });
const temp = mkdtempSync(join(root, 'node_modules/.cache/quest-mock-'));
const bundle = join(temp, 'mock.mjs');
await build({
  input: join(root, 'src/shared/api/mock/index.ts'),
  output: { file: bundle, format: 'esm' },
  logLevel: 'silent',
});
const { createMockApi, DEFAULT_MOCK_CONFIG, SCENARIOS } = await import(pathToFileURL(bundle).href);
rmSync(temp, { recursive: true, force: true });

/** The same "today" as TEST_NOW on the web and `-now 2026-12-16` on iOS: Wednesday. */
const NOW = new Date(2026, 11, 16);

mkdirSync(out, { recursive: true });
for (const scenario of SCENARIOS) {
  const api = createMockApi({ ...DEFAULT_MOCK_CONFIG, scenario, latency: 0, persist: false }, { now: () => NOW });
  const summary = await api.getSummary();
  writeFileSync(join(out, `summary-${scenario}.json`), `${JSON.stringify(summary, null, 2)}\n`);
}
// The demo shelf read on other days: Sunday ends the week, Monday starts a new one (streak measured to last week).
for (const day of [20, 21]) {
  const api = createMockApi(
    { ...DEFAULT_MOCK_CONFIG, scenario: 'demo', latency: 0, persist: false },
    { now: () => new Date(2026, 11, day) },
  );
  const summary = await api.getSummary();
  writeFileSync(join(out, `summary-demo-2026-12-${day}.json`), `${JSON.stringify(summary, null, 2)}\n`);
}
console.log(`Exported ${SCENARIOS.length + 2} summaries to ${out}`);

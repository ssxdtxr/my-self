// Stop: if source files changed, typecheck and run the related tests before the turn may end.
import { spawnSync } from 'node:child_process';
import { ROOT, readEvent } from './lib.mjs';

const event = await readEvent();
if (event.stop_hook_active) process.exit(0); // already continuing because of this hook: do not loop

const status =
  spawnSync('git', ['status', '--porcelain', '--untracked-files=all'], { cwd: ROOT, encoding: 'utf8' }).stdout ?? '';
const changed = status
  .split('\n')
  .map((l) => l.slice(3).trim())
  .filter((p) => /^src\/.*\.(ts|tsx)$/.test(p));
if (!changed.length) process.exit(0);

const bin = (name) => `${ROOT}/node_modules/.bin/${name}`;
const tsc = spawnSync(bin('tsc'), ['--noEmit', '--pretty', 'false'], { cwd: ROOT, encoding: 'utf8', timeout: 120_000 });
if (tsc.status !== 0) {
  process.stderr.write(
    `Typecheck fails (.claude/hooks/stop-check.mjs). Fix before finishing:\n${tsc.stdout.slice(0, 4000)}`,
  );
  process.exit(2);
}
const tests = spawnSync(bin('vitest'), ['related', '--run', '--reporter=dot', ...changed], {
  cwd: ROOT,
  encoding: 'utf8',
  timeout: 180_000,
});
if (tests.status !== 0) {
  process.stderr.write(
    `Tests related to your changes fail (.claude/hooks/stop-check.mjs):\n${(tests.stdout + tests.stderr).slice(-4000)}`,
  );
  process.exit(2);
}

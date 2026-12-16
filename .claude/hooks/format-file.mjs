// PostToolUse(Edit|Write|MultiEdit): format the file and auto-fix lint; report what remains.
import { spawnSync } from 'node:child_process';
import { ROOT, readEvent, repoPath } from './lib.mjs';

const event = await readEvent();
const path = repoPath(event.tool_input?.file_path);
if (!path || /^(node_modules|dist|coverage|\.scratch)\//.test(path)) process.exit(0);

const run = (bin, args) =>
  spawnSync(`${ROOT}/node_modules/.bin/${bin}`, args, { cwd: ROOT, encoding: 'utf8', timeout: 60_000 });

if (/\.(ts|tsx|js|mjs|css|json|md|html|ya?ml)$/.test(path)) run('prettier', ['--write', '--log-level=warn', path]);

if (/\.(ts|tsx|js|mjs)$/.test(path)) {
  const lint = run('eslint', ['--fix', '--max-warnings=0', path]);
  if (lint.status !== 0) {
    process.stderr.write(
      `ESLint still reports problems in ${path} (fix them before finishing):\n${lint.stdout}${lint.stderr}`,
    );
    process.exit(2);
  }
}

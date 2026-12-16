// PreToolUse(Edit|Write|MultiEdit): keep agents out of files they must not hand-edit.
import { block, readEvent, repoPath } from './lib.mjs';

const event = await readEvent();
const path = repoPath(event.tool_input?.file_path);
if (!path) process.exit(0);

const RULES = [
  [/^\.env(\..*)?$/, 'Environment files may hold secrets; edit .env.example instead and tell the user.'],
  [/^package-lock\.json$/, 'The lockfile is written by npm. Run npm install <pkg> instead.'],
  [/^\.github\//, 'CI config changes need the user to ask for them.'],
  [/^\.husky\/_\//, 'Husky internals are generated.'],
  [/^(dist|coverage|node_modules)\//, 'Generated directory.'],
];

for (const [pattern, reason] of RULES) {
  if (pattern.test(path)) block(`Blocked by .claude/hooks/protect-files.mjs: ${path} — ${reason}`);
}

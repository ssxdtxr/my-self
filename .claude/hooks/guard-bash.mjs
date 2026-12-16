// PreToolUse(Bash): refuse commands that destroy work or break project conventions.
import { block, readEvent } from './lib.mjs';

const event = await readEvent();
const cmd = String(event.tool_input?.command ?? '');

const RULES = [
  [/\bgit\s+push\b[^\n]*(--force\b|-f\b|--force-with-lease)/, 'Force push is not allowed. Ask the user.'],
  [/\bgit\s+reset\s+--hard\b/, 'git reset --hard discards work. Ask the user, or use git stash.'],
  [/\bgit\s+clean\s+-[a-z]*f/, 'git clean -f deletes untracked files. Ask the user.'],
  [/\bgit\s+(checkout|restore)\s+(--\s+)?\.(\s|$)/, 'Discarding all changes is not allowed. Ask the user.'],
  [
    /\bgit\s+(rebase|commit)\b[^\n]*--no-verify\b|\bgit\s+push\b[^\n]*--no-verify\b/,
    'Do not skip git hooks (--no-verify). Fix what they report.',
  ],
  [/\bgit\s+branch\s+-D\b/, 'Deleting a branch forcibly is not allowed. Ask the user.'],
  [/\brm\s+-[a-z]*r[a-z]*f?\s+(\/|~|\.\.?)(\s|$)/, 'Refusing to delete a root, home or the whole project.'],
  [/(^|[\s;&|])(pnpm|yarn|bun)\s/, 'This project uses npm only.'],
  [
    /\bnpm\s+(i|install)\b[^\n]*--force\b|--legacy-peer-deps/,
    'Do not force dependency resolution; fix the version conflict.',
  ],
];

for (const [pattern, reason] of RULES) {
  if (pattern.test(cmd)) block(`Blocked by .claude/hooks/guard-bash.mjs: ${reason}\nCommand: ${cmd}`);
}

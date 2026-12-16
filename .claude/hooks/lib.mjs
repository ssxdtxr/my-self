// Shared helpers for Claude Code hooks. Hooks get a JSON event on stdin; exit 2 + stderr blocks or reports back.
import { relative } from 'node:path';

export const ROOT = process.env.CLAUDE_PROJECT_DIR || process.cwd();

export async function readEvent() {
  let raw = '';
  for await (const chunk of process.stdin) raw += chunk;
  try {
    return JSON.parse(raw || '{}');
  } catch {
    return {};
  }
}

/** Repository-relative path with forward slashes, or null when outside the repo. */
export function repoPath(file) {
  if (!file) return null;
  const rel = relative(ROOT, file).split('\\').join('/');
  return rel.startsWith('..') ? null : rel;
}

export function block(message) {
  process.stderr.write(message + '\n');
  process.exit(2);
}

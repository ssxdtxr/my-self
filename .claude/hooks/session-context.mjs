// SessionStart: print a short project state; stdout becomes context for the session.
import { spawnSync } from 'node:child_process';
import { readdirSync, readFileSync } from 'node:fs';
import { ROOT } from './lib.mjs';

const git = (...args) => (spawnSync('git', args, { cwd: ROOT, encoding: 'utf8' }).stdout ?? '').trim();
const lines = [`Branch: ${git('branch', '--show-current') || '(none)'}`];
const dirty = git('status', '--porcelain').split('\n').filter(Boolean).length;
lines.push(`Uncommitted files: ${dirty}`);

try {
  const dir = `${ROOT}/.scratch/tickets`;
  const open = readdirSync(dir)
    .filter((f) => f.endsWith('.md'))
    .map((f) => {
      const text = readFileSync(`${dir}/${f}`, 'utf8');
      const status = /^Status:\s*(\S+)/m.exec(text)?.[1] ?? '?';
      const title = /^#\s*(.+)$/m.exec(text)?.[1] ?? f;
      return { status, title };
    })
    .filter((t) => ['ready', 'in-progress', 'review', 'blocked'].includes(t.status));
  lines.push(
    open.length ? 'Open tickets:\n' + open.map((t) => `- [${t.status}] ${t.title}`).join('\n') : 'Open tickets: none',
  );
} catch {
  lines.push('Open tickets: none');
}
process.stdout.write(`Книжный квест — session context\n${lines.join('\n')}\n`);

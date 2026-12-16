@AGENTS.md

## Claude Code specifics

- Subagents in `.claude/agents/`, skills in `.claude/skills/`, hooks in `.claude/settings.json` +
  `.claude/hooks/`. What each does and when to use it: `docs/agents/harness.md`.
- To see the app, start the `reading-quest` dev server from `.claude/launch.json` and open it in the browser pane.
- Hooks format every file you write and block a few dangerous commands; if a hook blocks you, read its message
  and fix the cause instead of working around it.

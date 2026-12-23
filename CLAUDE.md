@AGENTS.md

## Claude Code specifics

- Subagents in `.claude/agents/`, skills in `.claude/skills/`, hooks in `.claude/settings.json` +
  `.claude/hooks/`. What each does and when to use it: `docs/agents/harness.md`.
- To see the app, run `make screenshots` (or `make run` and `xcrun simctl io booted screenshot <file>`) and read the
  PNGs. Run long `make` targets in the background.
- Hooks format every Swift file you write and block a few dangerous commands; if a hook blocks you, read its
  message and fix the cause instead of working around it.

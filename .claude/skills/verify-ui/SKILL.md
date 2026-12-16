---
name: verify-ui
description: Check a screen of «Книжный квест» in the real browser in every state (loading, empty, error, success) using mock scenarios. Use after UI changes and before saying a UI ticket is done.
---

# Verify UI in the browser

1. Start the dev server: `.claude/launch.json` config `reading-quest` (port 5180), or `npm run dev`.
2. Mobile viewport 390×844. Add `&persist=0` so test clicks do not change saved mock data.
3. Walk the states:

| State        | URL                                                     |
| ------------ | ------------------------------------------------------- |
| success      | `/?scenario=demo` (also `newbie`, `legend`)             |
| empty        | `/?scenario=empty`                                      |
| streak lost  | `/?scenario=streak-lost`                                |
| quests done  | `/?scenario=quests-done`                                |
| loading      | `/?latency=3000`                                        |
| load error   | `/?fail=getSummary` (or the operation the screen reads) |
| save error   | `/?fail=addBook&failWith=network`                       |
| offline-like | `/?fail=all&failWith=network`                           |

4. For each: compare with the canvas board, tab through with the keyboard, check the retry path recovers
   (switch `fail` off in the dev panel and press retry), watch animations settle.
5. Screenshots may lag behind animations: when a state looks wrong, confirm via the DOM before reporting.
6. Report per state OK / difference, and the states you could not reach. Reset the viewport afterwards.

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

## iOS (`ios/`)

1. `cd ios && make check` must pass.
2. UI tests launch the app in each state with mock arguments (`-scenario`, `-latency`, `-fail`, `-failWith`,
   `-now 2026-12-16`) and call `saveScreenshot("<state>")`. `make screenshots` writes them to `ios/build/screenshots`.
3. Look at every screenshot next to its canvas board; check VoiceOver labels in the UI tests (queries by label).
4. Report per state OK / difference, and what could not be checked (motion, haptics, VoiceOver order).

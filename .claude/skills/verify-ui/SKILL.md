---
name: verify-ui
description: Check a screen of «Книжный квест» in the iOS simulator in every state (loading, empty, error, success) using mock launch arguments. Use after UI changes and before saying a UI ticket is done.
---

# Verify UI in the simulator

1. `cd ios && make check` must pass.
2. UI tests launch the app in each state with mock arguments and call `saveScreenshot("<state>")`:

| State        | Launch arguments (always with `-now 2026-12-16 -persist 0`)                  |
| ------------ | ---------------------------------------------------------------------------- |
| success      | `-scenario demo` (also `newbie`, `legend`)                                   |
| empty        | `-scenario empty`                                                            |
| streak lost  | `-scenario streak-lost`                                                      |
| quests done  | `-scenario quests-done`                                                      |
| loading      | `-latency 3000`                                                              |
| load error   | `-fail getSummary` (or the operation the screen reads)                       |
| save error   | `-fail addBook -failWith network`                                            |
| offline-like | `-fail all -failWith network`                                                |
| large text   | `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL` |

3. `make screenshots` writes them to `ios/build/screenshots`. Look at every one next to its canvas board: layout,
   clipping, truncation, words broken mid-word, overflow at large text.
4. Report per state OK / difference, and what could not be checked (motion, haptics, VoiceOver order on a device).

---
name: write-spec
description: Write a spec for a screen or feature of «Книжный квест» in .scratch/specs/ before any code. Use when the user wants to plan or discuss a feature, or says "спека", "опиши фичу", "спланируй экран".
---

# Write a spec

1. Read `docs/design.md` and find the canvas boards for the feature; read `docs/api.md`, `docs/game-rules.md`,
   `docs/ios.md` and existing specs in `.scratch/specs/` (do not duplicate).
2. Clarify with the user one question at a time, each with your recommended answer. Stop when behaviour,
   acceptance criteria and scope are clear. Record decisions, not the conversation.
3. Write `.scratch/specs/NNN-<slug>.md` (next free number):

```md
# NNN: <feature>

Status: draft
Boards: <canvas board names>

## Problem

## Behaviour

### Success · ### Loading · ### Empty · ### Error · ### Disabled / in progress

(what the user sees and can do in each; copy in Russian)

## Data

QuestAPI operations used; missing data → Open questions (never invent endpoints).

## Motion and accessibility

VoiceOver phrases, Dynamic Type, Reduce Motion.

## Out of scope

## Open questions
```

4. Show the user the summary and the open questions. Status becomes `ready` only after the user agrees.
   Next step: skill `slice-tickets`.

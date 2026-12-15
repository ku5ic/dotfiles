---
name: rd
description: Open revdiff in a tmux popup, or a WezTerm split outside tmux, before Claude reads anything, then act on the annotations. Use when the user types /rd, with optional refs and revdiff flags.
disable-model-invocation: true
argument-hint: "[base] [against] [revdiff flags]"
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/review.sh" *)
---

The popup opened and closed while this skill loaded. With no refs, revdiff showed the uncommitted changes.

## Annotations

```!
"${CLAUDE_SKILL_DIR}/scripts/review.sh" $ARGUMENTS
```

## What to do

- A review longer than 2 minutes moves to the background, and the block above says so. Wait for its exit notification, then read the output file it names and go on below.
- `No annotations.` above: say so in one line and stop.
- Each `## file:line (type)` block is one annotation. `(+)` is an added line, `(-)` a removed one, `(file-level)` the whole file.
- An annotation with `??` in it, or starting with explain, why, what, how, or clarify, is a question. Answer it in the reply and change nothing for it.
- Every other annotation asks for a change. Make it, then give one line per annotation naming what changed.
- To check the fixes, the user types `/rd` again.

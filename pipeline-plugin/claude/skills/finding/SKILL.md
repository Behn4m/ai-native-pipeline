---
description: Record a finding (gap, contradiction or wrong assumption in the system design) in the findings archive, open a design repo issue for design findings, and pause the affected task. Use whenever the system design is missing something, contradicts itself or is wrong, instead of coding around it. Usable at any step in a code repo.
allowed-tools: Read Bash(git worktree *) Bash(git fetch *) Bash(git -C .pipeline/findings *) Bash(git -C design *) Bash(git check-ignore *) Bash(gh issue *) Bash(gh api *)
arguments: []
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/finding.md` using the values above.

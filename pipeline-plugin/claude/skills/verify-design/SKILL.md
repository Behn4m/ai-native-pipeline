---
description: Step 13 of the pipeline. Independently check that the finished code matches the updated design and every decided finding, before the PR. Run in a code repo.
disable-model-invocation: true
context: fork
background: false
allowed-tools: Read Bash(git -C design *) Bash(git -C .pipeline/findings *) Bash(git diff *) Bash(git log *)
arguments: []
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/verify-design.md` using the values above.

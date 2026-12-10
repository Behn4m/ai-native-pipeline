---
description: Read the state of this repo's design finding issues into the findings archive, at any time; and at step 11, check that every design finding is decided and report open local findings as design repo issues or known issues. Run in a code repo.
argument-hint: [F-xxx | all]
disable-model-invocation: true
allowed-tools: Read Bash(git -C .pipeline/findings *) Bash(git -C design *) Bash(gh issue *) Bash(gh api *)
arguments: [scope]
---

Input (`scope`): $ARGUMENTS

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/findings-sync.md` using the values above.

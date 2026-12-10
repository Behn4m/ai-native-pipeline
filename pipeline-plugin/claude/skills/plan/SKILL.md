---
description: Step 4 of the pipeline. Write docs/subsystem-design.md and docs/plan.md from the subsystem spec. No code. Run in a code repo.
argument-hint: [work item links]
arguments: [work_items]
disable-model-invocation: true
allowed-tools: Read Bash(git -C design show *) Bash(git -C design rev-parse *) Bash(gh pr list *) Bash(gh pr view *)
---

Work items (`work_items`, optional): $ARGUMENTS

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/plan.md` using the values above.

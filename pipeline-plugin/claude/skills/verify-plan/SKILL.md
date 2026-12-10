---
description: Step 5 of the pipeline. Independently check the subsystem spec and plan against the system design and prd.md, and list deviations for green light. Run in a code repo.
arguments: []
disable-model-invocation: true
context: fork
background: false
allowed-tools: Read Bash(git -C design show *) Bash(git -C design rev-parse *) Bash(git -C design diff *)
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/verify-plan.md` using the values above.

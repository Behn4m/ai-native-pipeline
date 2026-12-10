---
description: Step 17 of the pipeline, in each code repo after the design PR is merged (step 16): point the design submodule at design main, squash-merge the code PR and close the project's findings. Run in a code repo.
disable-model-invocation: true
allowed-tools: Read Bash(git -C design show *) Bash(git -C design rev-parse *)
arguments: []
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/merge.md` using the values above.

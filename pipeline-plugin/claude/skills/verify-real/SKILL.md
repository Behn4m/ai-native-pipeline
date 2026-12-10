---
description: Step 9 of the pipeline. Guide the human through the acceptance criteria on the real product environment and write the test report. Run in a code repo.
disable-model-invocation: true
allowed-tools: Read Bash(git -C design show *) Bash(git -C design rev-parse *)
arguments: []
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/verify-real.md` using the values above.

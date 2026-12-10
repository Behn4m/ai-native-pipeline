---
description: Step 2 of the pipeline. Write or update the system design on a design branch, open the design PR as a draft and ask the System designer to approve it by marking it ready for review. Also commits the design changes the System designer approves for design finding issues. Run in the design repo.
argument-hint: <project-slug>
disable-model-invocation: true
arguments: [project]
allowed-tools: Read
---

Input (`project`): $ARGUMENTS

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/design.md` using the values above.

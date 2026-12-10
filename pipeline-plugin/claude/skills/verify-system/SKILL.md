---
description: Step 11 of the pipeline, in the design repo. The System designer checks each decided design finding at system level, with a test they choose, and closes its issue as resolved, deferred or known issue. The test and the outcome are recorded in verification/<project>.md. Run after the code repos' sim and real tests, or earlier for an issue the developers say is addressed.
argument-hint: <project-slug>
disable-model-invocation: true
arguments: [project]
allowed-tools: Read
---

Input (`project`): $ARGUMENTS

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/verify-system.md` using the values above.

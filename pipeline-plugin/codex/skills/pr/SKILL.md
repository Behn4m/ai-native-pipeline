---
name: pipeline-pr
description: Step 14 of the pipeline. Open the code PR linked to its work items in the task manager, after the conformance check passed and the human said go. Run in a code repo.
---

<!-- inputs: -->

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/pr.md` under the pipeline root.

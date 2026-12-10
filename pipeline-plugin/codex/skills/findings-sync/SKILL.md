---
name: pipeline-findings-sync
description: Read the state of this repo's design finding issues into the findings archive, at any time; and at step 11, check that every design finding is decided and report open local findings as design repo issues or known issues. Run in a code repo.
---

<!-- inputs: scope -->

Take the declared input from the skill invocation.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/findings-sync.md` under the pipeline root.

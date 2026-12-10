---
name: pipeline-verify-system
description: Step 11 of the pipeline, in the design repo. The System designer checks each decided design finding at system level, with a test they choose, and closes its issue as resolved, deferred or known issue. The test and the outcome are recorded in verification/<project>.md. Run after the code repos' sim and real tests, or earlier for an issue the developers say is addressed.
---

<!-- inputs: project -->

Take the declared input from the skill invocation.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/verify-system.md` under the pipeline root.

---
name: pipeline-spec
description: Derive or update a subsystem spec from an approved design branch. Run in a code repo.
---

<!-- inputs: subsystem, branch -->

Take the declared inputs from the skill invocation.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/spec.md` under the pipeline root using the values above.

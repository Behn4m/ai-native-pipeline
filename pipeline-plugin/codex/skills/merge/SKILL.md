---
name: pipeline-merge
description: Step 17 of the pipeline, in each code repo after the design PR is merged (step 16): point the design submodule at design main, squash-merge the code PR and close the project's findings. Run in a code repo.
---

<!-- inputs: -->

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/merge.md` under the pipeline root.

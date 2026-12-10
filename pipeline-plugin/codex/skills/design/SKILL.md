---
name: pipeline-design
description: Step 2 of the pipeline. Write or update the system design on a design branch, open the design PR as a draft and ask the System designer to approve it by marking it ready for review. Also commits the design changes the System designer approves for design finding issues. Run in the design repo.
---

<!-- inputs: project -->

Take the declared input from the skill invocation.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/design.md` under the pipeline root.

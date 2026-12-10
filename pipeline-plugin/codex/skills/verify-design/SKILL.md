---
name: pipeline-verify-design
description: Step 13 of the pipeline. Independently check that the finished code matches the updated design and every decided finding, before the PR. Run in a code repo.
---

<!-- inputs: -->

Run this skill in a fresh session that did not author the code, spec, or findings. If the authoring conversation is present, stop and ask for an independent session.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/verify-design.md` under the pipeline root.

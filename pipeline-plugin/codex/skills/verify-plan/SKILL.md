---
name: pipeline-verify-plan
description: Step 5 of the pipeline. Independently check the subsystem spec and plan against the system design and prd.md, and list deviations for green light. Run in a code repo.
---

<!-- inputs: -->

Run this skill in a fresh session that did not author the spec or plan. If the authoring conversation is present, stop and ask for an independent session.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/verify-plan.md` under the pipeline root.

---
name: pipeline-plan
description: Step 4 of the pipeline. Write docs/subsystem-design.md and docs/plan.md from the subsystem spec. No code. Run in a code repo.
---

<!-- inputs: work_items -->

Take any optional work item links from the skill invocation.

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/plan.md` under the pipeline root.

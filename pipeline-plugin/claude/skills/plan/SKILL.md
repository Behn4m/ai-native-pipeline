---
description: Step 4 of the pipeline. Write docs/subsystem-design.md and docs/plan.md from the subsystem spec. No code. Run in a code repo.
argument-hint: [work item links]
disable-model-invocation: true
allowed-tools: Bash(git -C design show *) Bash(git -C design rev-parse *)
---

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

Run in a **code repo**. No code in this step.

Work items: $ARGUMENTS (optional)

One plan per code repo per project, covering all its milestones. Each task names its milestone and work item.

1. Read `docs/spec.md` and every system design doc it cites. Confirm `design_sha` in the spec matches `git -C design rev-parse HEAD`; if not, stop and ask whether to rerun `/pipeline:spec`. Confirm you are on `work/<project>`.
2. Fill `docs/subsystem-design.md` from `${CLAUDE_PLUGIN_ROOT}/templates/subsystem-design.md`.
3. Fill `docs/plan.md` from `${CLAUDE_PLUGIN_ROOT}/templates/plan.md` with `status: draft`:
   - Every spec item maps to a module and task.
   - Every AC maps to a test.
   - Every place the plan narrows the spec is listed under Deviations. A deviation never changes the system design; if covering something needs a design change (a missing error case, a new field, a looser limit), it is a design finding.
   - Open points are split into design questions and product questions.
   - Tasks are small enough to build and test one at a time. Each names its milestone (from the design PR) and the work item for that milestone: from the arguments, or ask the human. A task without a work item is listed as an open point.
4. If a design question blocks the plan or would need a design change, run `/pipeline:finding` for it and stop.
5. Commit `docs/plan.md` and `docs/subsystem-design.md` (`plan: <project>`, status draft) and push.
6. Report the plan summary and tell the human to run `/pipeline:verify-plan`.

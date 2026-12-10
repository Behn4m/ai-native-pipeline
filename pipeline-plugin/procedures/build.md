# Build the approved plan

Inputs: the absolute pipeline root supplied by the entry point. Gather any required details from the user or repo as described below.

When calling the `finding` step, invoke its installed skill if this agent can invoke skills. Otherwise read and follow `procedures/finding.md` under the same pipeline root.

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

Run in a **code repo**.

1. Read `docs/plan.md`. If its `status` is not `approved`, stop and say green light is missing. If `docs/plan.md` or `.pipeline/verify-report.md` has uncommitted changes, commit them (`plan approved`) and push; this records the green light.
2. Confirm `design_sha` in the spec matches `git -C design rev-parse HEAD`. If not, stop and ask the human to rerun `spec`. Then check for a design update made by another repo's finding: `git -C design fetch -q origin` and compare `design_sha` with `origin/<design_branch>`. If the branch moved, list the IDs it changed (`git -C design diff <design_sha> origin/<design_branch>`: `AC-`, `CMP-`, `DF-`, `UF-`, `CON-` IDs in changed rows) and the plan tasks that map any of them. Do not work on those tasks until this repo takes the update (`spec`, step 12); other tasks may continue. Tell the human which tasks wait and why.
3. Run `<pipeline-root>/scripts/attach-findings.sh`. If it reports `unreachable`, stop: open findings cannot be ruled out. Then read the findings in `.pipeline/findings/<project>/` (project = `design_branch` in the spec without `design/`):
   - `open`: do not work on the affected task. Work on other tasks, or stop if none are left.
   - `decided`, scope `local`: implement the decision in the affected task.
   - `decided`, scope `design`: do not work on the affected task until this repo takes the design update and the finding is `applied` (tell the human to run `spec`, step 12).
   - `applied`: the system design already states the decision; follow the system design.
4. Confirm you are on `work/<project>`; switch to it if not. Never work on main.
5. Implement tasks in plan order. After every change, run the build, unit tests and lint from CLAUDE.md. Fix failures before moving on. When a task builds and passes, commit it (`T<n>: <task title>`) and push.
6. Implement only what the plan, the system design and decided findings say. If the plan is wrong in a small, local way, note it for the human. If the system design is wrong or missing something, run the `finding` step and pause that task; other tasks may continue.
7. Commit and push only to `work/<project>`. Never open a PR or push to main; that is steps 14 and 17.
8. Report: tasks done, tasks paused on findings, build and unit test status, and anything that deviated from the plan. Then tell the human to run `verify-sim`.

# Cookbook

Recipes for running work through the pipeline. Setup is in the [README](README.md#start-a-product); rules are in [PIPELINE.md](PIPELINE.md).

## Run a project through the pipeline

A project is a new update to `prd.md`, handed to the development teams ([terms](PIPELINE.md#terms)).

| # | Who | Where | Do |
|---|---|---|---|
| 1 | You | Task manager + design repo | Create the project and its milestones in your task manager from `task-manager/project-template.md`. On branch `design/<project>`, change `prd.md`: add or change `AC-` IDs (next free ID; retire, never renumber), with Subsystems `TBD`. For the first project the PRD is already merged by `/pipeline:prd`; just create the branch. |
| 2 | Design session, then System designer | Design repo | `/pipeline:design <project>` → draft design PR. The System designer reviews it (optionally with the flow trace) and approves by marking it **ready for review**. Developers choose the code repo for any new subsystem and create it with `/pipeline:init-code`. |
| 3 | Code session | Each affected code repo | `/pipeline:spec <subsystem> design/<project>` → `docs/spec.md` on branch `work/<project>` (stops if the design is not approved) |
| 4 | Code session | Code repo | `/pipeline:plan` → one `docs/plan.md` for the project, tasks tagged with milestone and work item;, `docs/subsystem-design.md` |
| 5 | Reviewer subagent | Code repo | `/pipeline:verify-plan` → `.pipeline/verify-report.md` |
| 6 | You | | Read the report. To approve, set `status: approved` in `plan.md`. To revise, go back to step 4. `/pipeline:build` commits your approval. |
| 7 | Code session | Code repo | `/pipeline:build` |
| 8 | Code session | Code repo | `/pipeline:verify-sim` |
| 9 | You + session | Real environment | `/pipeline:verify-real` |
| 10 | You | | Review the diff. Say "go" or send it back to build. |
| 11 | System designer, then code session | Design repo, then code repo | `/pipeline:verify-system <project>` → the System designer checks each decided finding with a test they choose and closes it as resolved, deferred or known issue (recorded); then `/pipeline:findings-sync` → checks every design finding issue is closed; you choose issue or known issue for open local ones |
| 12 | Code session | Code repo | Take the latest design update: `/pipeline:spec <subsystem> design/<project>`. Done earlier whenever progress allows; required here. |
| 13 | Reviewer subagent | Code repo | `/pipeline:verify-design` → `.pipeline/conformance-report.md`. Fail: back to step 7. |
| 14 | Code session | Code repo | `/pipeline:pr` |
| 15 | Product management (or the System designer, whoever didn't open the design PR) | Design PR | When every box under "Affected subsystems" is ticked, approve the design PR on GitHub. A comment or a chat message is not an approval. If one person holds both roles, they confirm explicitly instead. |
| 16 | You | Design repo | Merge the design PR (once for the project), after checking the approval is on its head commit. |
| 17 | Code session | Each code repo | `/pipeline:merge` |

## Handle a finding

The agent raises it with `/pipeline:finding`, writes it to the findings archive (`.pipeline/findings/<project>/F-xxx.md`, on the `pipeline/findings` branch) and pauses the affected task. Other tasks may continue.

**Local finding** (only this repo's internals; the system design stays as it is):

1. Product management chooses in the terminal. The agent records the decision and continues the build with it.
2. The code PR lists it.

**Design finding** (covering it changes a system design doc):

1. The agent opens an issue in the design repo: problem, evidence and a suggested design change, labelled `finding` and `project:<project>`, assigned to the System designer and @mentioning them.
2. The System designer decides. Comments on the issue decide nothing.
   - **Change the design:** commit to the design branch with the issue in the message (`design: claim code DF-007 (#12)`), on GitHub or through `/pipeline:design <project>`. A `prd.md` change is committed by product management, except the Subsystems column, which the System designer commits.
   - **Duplicate:** close the issue as `duplicate` of the original.
   - **Skip:** close the issue as `not planned`, with the reason.
3. In the code repo, `/pipeline:findings-sync` reads the issue and records the decision.
4. Take the design update when progress allows: `/pipeline:spec <subsystem> design/<project>`. A task blocked by the finding takes it first. The finding becomes `applied` and the plan is refreshed; the issue stays open.
5. Other code repos see "design update" at session start and take it when their progress allows; all take it before the merge gate.

**System-level check** (step 11): the System designer runs `/pipeline:verify-system <project>` in the design repo. For each decided issue they choose the test, see the result, and close the issue as resolved, deferred or known issue, or leave it open to decide again. The test and the outcome are recorded in `verification/<project>.md`. Then every design finding issue must be closed. For open local findings, you choose per finding between a GitHub issue in the design repo or a known issue in the code PR description.

## Handle a test failure

The test report classifies each failure:

- **implementation** → `/pipeline:build`
- **design** → becomes a finding (see above)
- **environment** → fix the setup and rerun.

On the 3rd failure of the same AC, it becomes a finding.

## Look up why something was decided

- **The system design says X:** the merged design PR that changed that file holds the decision; the finding issues its commits reference (`#12`) hold the gaps behind it.
- **A finding's full history:** the `pipeline/findings` branch of the code repo that raised it, under `<project>/`.

## Change the pipeline

1. Edit the skill, template or hook in this repo.
2. Bump `version` in `pipeline-plugin/.claude-plugin/plugin.json`.
3. Open a PR and merge it.
4. Everyone runs `/plugin marketplace update done-ai-native`.

## Quick rules

- Never edit `design/` from a code repo. A hook blocks it.
- Only humans set `status: approved` on a plan and decide findings: product management for local ones and anything in `prd.md`, the System designer for design ones.
- Code repos start only from an approved system design. Design decisions reach the system design as design updates; each repo takes them when progress allows, and before the merge gate.
- The design PR merges once, after every affected subsystem's code PR is open; then each code PR merges.
- Each code repo works on `work/<project>`; skills commit and push there. Nothing reaches main before step 17.
- Cite IDs, don't copy content.

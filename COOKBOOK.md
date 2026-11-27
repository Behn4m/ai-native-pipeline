# Cookbook

Recipes for running work through the pipeline. Setup is in the [README](README.md#initialize-repos); rules are in [PIPELINE.md](PIPELINE.md).

## Bring an existing product into the pipeline (Project 0)

Once per product, before its first project. A new product skips this: its first project writes the system design ([Project 0](PIPELINE.md#project-0-baseline)).

| # | Who | Where | Do |
|---|---|---|---|
| 1 | You | Your machine | Create the design repo from the scaffold ([README](README.md#2-create-the-design-repo-once-per-product)) and clone every code repo locally. |
| 2 | Design session | Design repo | `/pipeline:baseline <code-repo-path> ...` → draft baseline design PR on `design/baseline` |
| 3 | You | Baseline design PR | Check the evidence for each ID. Answer the open questions in the design session; it updates the branch. |
| 4 | You | Linear | Decide each mismatch: make it the first project, or record it as a known issue. |
| 5 | You | Design repo | Merge the baseline PR. No code PRs are needed. |
| 6 | You | Each code repo | Set it up against design main ([README](README.md#3-create-a-code-repo-once-per-subsystem)), citing the `CMP-` IDs the baseline defined. |

## Run a project through the pipeline

A project is a new update to `prd.md`, handed to the development teams ([terms](PIPELINE.md#terms)).

| # | Who | Where | Do |
|---|---|---|---|
| 1 | You | Linear + design repo | Create the Linear project and its milestones from `linear/project-template.md`. On branch `design/<project>`, change `prd.md`: add or change `AC-` IDs (next free ID; retire, never renumber). |
| 2 | Design session | Design repo | `/pipeline:design <project>` → design PR opened |
| 3 | Code session | Each affected code repo | `/pipeline:spec <subsystem> design/<project>` → `docs/spec.md` on branch `work/<project>` |
| 4 | Code session | Code repo | `/pipeline:plan <linear-issue>` → `docs/plan.md`, `docs/subsystem-design.md` |
| 5 | Reviewer subagent | Code repo | `/pipeline:verify-plan` → `.pipeline/verify-report.md` |
| 6 | You | | Read the report. To approve, set `status: approved` in `plan.md`. To revise, go back to step 4. `/pipeline:build` commits your approval. |
| 7 | Code session | Code repo | `/pipeline:build` |
| 8 | Code session | Code repo | `/pipeline:verify-sim` |
| 9 | You + session | Real environment | `/pipeline:verify-real` |
| 10 | You | | Review the diff. Say "go" or send it back to build. |
| 11 | Code session | Code repo | `/pipeline:findings-sync` → decided findings become design PR suggestions; you choose issue or known issue for open ones |
| 12 | You | Design PR on GitHub | Commit the suggestions (edit them if needed). Then rerun `/pipeline:spec <subsystem> design/<project>` in the code repo. |
| 13 | Reviewer subagent | Code repo | `/pipeline:verify-design` → `.pipeline/conformance-report.md`. Fail: back to step 7. |
| 14 | Code session | Code repo | `/pipeline:pr` |
| 15 | You | Design PR | When every box under "Affected subsystems" is ticked, confirm the merge. |
| 16 | You | Design repo | Merge the design PR (once for the project). |
| 17 | Code session | Each code repo | `/pipeline:merge` |

## Handle a finding

The agent raises it with `/pipeline:finding`, writes it to the findings archive (`.pipeline/findings/<project>/F-xxx.md`, on the `pipeline/findings` branch), pauses the affected task and asks you to choose an option. Answer in the terminal.

**Local finding** (only this subsystem is affected):

1. You choose. The agent records the decision and continues the build with it.
2. The decision reaches the system design at step 11, together with the others.

**Cross-system finding** (touches an interface, a shared constraint or another subsystem's component):

1. You choose. The agent records the decision; the affected task stays paused.
2. Run `/pipeline:findings-sync F-xxx`. It posts the design change on the design PR.
3. Commit the suggestion on GitHub.
4. Rerun `/pipeline:spec <subsystem> design/<project>`. The finding becomes `applied` and the build continues.
5. Other subsystems see "design changed, rerun `/pipeline:spec`" when their next session starts.

**Undecided at the end** (step 11): you choose per finding between a GitHub issue in the design repo or a known issue in the code PR description.

## Handle a test failure

The test report classifies each failure:

- **implementation** → `/pipeline:build`
- **design** → becomes a finding (see above)
- **environment** → fix the setup and rerun.

On the 3rd failure of the same AC, it becomes a finding.

## Look up why something was decided

- **The system design says X:** the merged design PR that changed that file holds the decision, and its comments hold the findings behind it.
- **A finding's full history:** the `pipeline/findings` branch of the code repo that raised it, under `<project>/`.

## Change the pipeline

1. Edit the skill, template or hook in this repo.
2. Bump `version` in `pipeline-plugin/.claude-plugin/plugin.json`.
3. Open a PR and merge it.
4. Everyone runs `/plugin marketplace update done-ai-native`.

## Quick rules

- Never edit `design/` from a code repo. A hook blocks it.
- Only you set `status: approved` on a plan and decide findings.
- Cross-system decisions reach the system design before the build continues; local decisions reach it before the PR.
- The design PR merges once, after every affected subsystem's code PR is open; then each code PR merges.
- Each code repo works on `work/<project>`; skills commit and push there. Nothing reaches main before step 17.
- Cite IDs, don't copy content.

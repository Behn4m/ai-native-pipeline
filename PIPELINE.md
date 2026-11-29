# Pipeline rulebook

The system design repo is the single source of truth. Code repos implement against it and never change it. Every gap found during implementation goes to a human; agents never code around it. Design gaps go to the System designer on the design PR. Every decision reaches the system design before the code merges.

## Terms

| Term | Means | Lives in |
|---|---|---|
| Product | What the product does now | `prd.md` and the system design on design main |
| Project | A new update to `prd.md`, handed to the development teams. Every design change belongs to a project. | `design/<project>` branch, one design PR, one Linear project, `work/<project>` in each code repo |
| Milestone | A delivery stage within a project | Linear milestone (one Linear issue per code repo); listed in the design PR |

## Roles

| Role | Where | Does |
|---|---|---|
| Product management (human) | Linear, design repo | Scopes the project and owns `prd.md`. Approves any finding suggestion that changes `prd.md`, decides local findings, gives green light, confirms merges. |
| System designer (human) | Design repo, design PR | Owns the system design. Approves it at the end of step 2, before any code repo starts. Decides design findings on the design PR: approves the suggestion, or rejects it and covers the gap another way. May use AI tools for any check. |
| Developers (human) | Code repos | Decide which code repos the subsystems need and name them (after step 2). Run the implementation sessions and choose when each repo takes a design update. May use AI tools. |
| Design session (agent) | Design repo | The only agent that edits system design docs. Writes the system design and commits changes the System designer approved. |
| Implementation session (agent, one per code repo) | Code repo | Writes the subsystem spec, plan and code. Reads design through the `design/` submodule only. Raises findings; posts design findings to the design PR with a suggestion. |
| Reviewer (independent subagent) | Code repo | Checks the plan (step 5) and the finished code (step 13) against the system design. Never saw them being written. |

GitHub access decides who holds a human role. Only the System designer and product management have write access to the design repo; developers have read access and comment on design PRs. A design decision is a commit on the design branch that cites the finding; since only those two can push there, the commit is the authority. Replies on the PR are discussion only. Agents never approve or commit a decision in a human's name. Design sessions run under a design repo writer's account.

## Steps

| # | Step | Owner | Input | Output | Gate |
|---|---|---|---|---|---|
| 1 | Project scope | Human | Need | `prd.md` change on `design/<project>`, Linear project with milestones | |
| 2 | System design | Design session, then System designer | `prd.md` change | Design branch, updated system design docs, design PR stating the decision, System designer approval on the PR; developers choose a code repo for each new subsystem | System designer |
| 3 | Subsystem spec | Implementation session | Approved design branch | `work/<project>` branch, `docs/spec.md` | |
| 4 | Implementation plan | Implementation session | `docs/spec.md` | `docs/subsystem-design.md`, `docs/plan.md` | |
| 5 | Verify plan | Reviewer | Spec, plan, design, `prd.md` | `.pipeline/verify-report.md` with deviations | Must pass |
| 6 | Green light | Human | Verify report | Plan `status: approved`, or revise | Human |
| 7 | Build | Implementation session | Approved plan, decided findings | Code committed task by task on `work/<project>` | Plan approved, no blocking findings |
| 8 | Verify on simulation | Implementation session | Code, project ACs, regression tests | `.pipeline/test-report.md` | |
| 9 | Verify on real scenario | Human and implementation session | Code, project ACs | `.pipeline/test-report.md` | |
| 10 | Review diff | Human | Diff and reports | Go, or back to step 7 | Human |
| 11 | Findings check | Implementation session | Findings archive, design PR | Every design finding decided on the design PR; open local findings reported as issues or known issues | |
| 12 | Take design update | Implementation session | Design branch head | Submodule at the design branch head, `/pipeline:spec` rerun, plan refreshed | |
| 13 | Conformance check | Reviewer | Code, spec, updated design, findings | `.pipeline/conformance-report.md` | Must pass |
| 14 | Open code PR | Implementation session | Go, conformance pass | Code PR linked to Linear | |
| 15 | Confirm merge (once per project) | Human | Design PR, every affected subsystem's code PR | Explicit confirmation | Human: every affected subsystem is at step 14 and its conformance report checked the current design branch head |
| 16 | Merge design PR (once per project) | Human | Confirmation | Design main updated | |
| 17 | Point submodule at design main, merge code PR (each code repo) | Implementation session | Design main | Code PR squash-merged | |

### Work branch

Each code repo does all work for a project on `work/<project>` (project = design branch without `design/`), created by `/pipeline:spec`. Skills commit their outputs there and push after every commit, so no work lives only on one machine:

- Spec and the design submodule pointer (step 3).
- Plan (step 4).
- Verify report and the human's approval, committed by `/pipeline:build` at its start.
- Code after every task (step 7).
- Test reports (steps 8–9).
- Conformance report, committed by `/pipeline:pr`.

Pushing the work branch is not a PR. Nothing reaches main until step 17.

### Merging a project

One design PR serves every affected subsystem, so it merges once: after every subsystem in its "Affected subsystems" checklist has an open code PR with a passing conformance report against the current design branch head. A subsystem that finishes early waits with its code PR open. If the design branch moves after a subsystem's conformance check (for example, another subsystem's design finding was approved), that subsystem takes the update (step 12) and reruns `/pipeline:verify-design` before the gate.

## Findings

A finding is a gap, contradiction or wrong assumption in the system design, found at any step.

### Where findings live

Each code repo has a **findings archive**: a branch `pipeline/findings` that shares no history with the code and is never merged. It is checked out as a git worktree at `.pipeline/findings/`, which code branches ignore. Findings never enter `main` or a code PR; they stay as the record of gaps and decisions.

```
pipeline/findings
└── <project>/
    ├── F-001.md
    └── F-002.md
```

A clone checks out only one branch and a worktree is local to each machine, so a fresh clone has no `.pipeline/findings/`. The session-start hook and every skill that reads findings run `attach-findings.sh`, which attaches the archive or updates it. `/pipeline:finding` creates the branch the first time, and commits and pushes every change to it. If origin can't be reached, `build`, `verify-design`, `findings-sync`, `pr` and `merge` stop. Nobody switches branches.

### Scope

Every finding is classified when it is raised:

| Scope | Means | Decided by | Where |
|---|---|---|---|
| `local` | Only this repo's internals are affected; the system design stays as it is. | Product management, in the code repo session | Findings archive; listed in the code PR |
| `design` | The fix changes a system design doc: an interface (`DF-`), a constraint (`CON-`), a component, a user flow or an AC, in any subsystem. | System designer on the design PR. If the suggestion changes `prd.md` (goal, scope or AC), product management approves too. | Findings archive and a review on the design PR |

### Lifecycle

| Status | Set by | Means |
|---|---|---|
| `open` | `/pipeline:finding` | Raised and waiting for a decision. A `design` finding is already posted on the design PR. |
| `decided` | Human (recorded by `/pipeline:finding` or `/pipeline:findings-sync`) | Decision written in the finding. |
| `synced` | `/pipeline:findings-sync` (step 11) | Still open at the end, reported as a design repo issue or a known issue. |
| `applied` | `/pipeline:spec` | The decision is on the design branch and in this repo's spec. |
| `closed` | `/pipeline:merge` | The design PR with the decision is merged. |

### Flow

1. The agent raises the finding and pauses the affected task. Other tasks may continue.
2. **Local finding:** product management decides in the session. The build implements the decision; the code PR lists it.
3. **Design finding:** the agent posts it right away as a review on the design PR, with a suggestion: the design change that would cover the gap. The System designer decides by committing to the design branch: the suggestion, or another way to cover the gap. The commit message cites the finding (`<repo>#F-xxx`). If it changes `prd.md`, product management commits that part. Each such commit is a new design update.
4. `/pipeline:findings-sync` finds the commit that cites the finding and records it as the decision.
5. **Design updates:** each code repo takes an update (step 12) when its progress allows. A task blocked by a design finding takes the update before it continues. Every repo is on the final design head before the merge gate (step 15).
6. **At step 11**, every design finding must be decided. Every open local finding becomes either a design repo issue or a known issue in the code PR; you choose per finding. A design repo issue is resolved by a later project.
7. **At step 13**, the reviewer checks that the code matches the design and that every decision is in it.

Duplicate design findings from several repos meet on the same design PR; the System designer answers once and links the duplicates. System-level results that span subsystems (for example a real test at step 9) are raised as design findings.

## Acceptance criteria per project

`prd.md` holds every AC of the product, so each subsystem spec splits the ACs that apply to it:

- **Project ACs:** added or changed on this project's design branch. They must pass in sim and real (as each AC's "Verified by" says).
- **Regression ACs:** all other non-retired ACs of the subsystem. The repo's automated tests cover them and must stay green; they are not re-verified by hand.

## Test failures

At steps 8 and 9 every failure is classified:

- **Implementation**: back to step 7.
- **Design**: raise a finding.
- **Environment**: fix the setup, rerun.

After 3 failed attempts on the same acceptance criterion, stop and raise a finding.

## IDs

Every design element has a stable ID. Specs, plans, tests and PRs cite IDs instead of restating content.

| Prefix | Defined in | Meaning |
|---|---|---|
| `AC-` | `prd.md` | Acceptance criterion |
| `CMP-` | `components.md` | Component |
| `DF-` | `dataflow.md` | Interface between components |
| `UF-` | `userflow.md` | User flow |
| `CON-` | `constraints.md` | Constraint |
| `F-` | Findings archive, `<project>/` | Finding. Cite it as `<repo>#F-001` outside its repo. |

## Rules

- System design docs hold no code and no history. Decisions live in design PR descriptions and comments.
- Every project starts with a change to `prd.md`; a design branch without one is not a project.
- New IDs take the next number free on design main and on every open `design/*` branch. IDs are never renumbered or reused; removed ones are marked retired.
- Interfaces are defined only in `dataflow.md`. A spec or plan that needs a new or changed interface raises a design finding; a plan deviation never changes the design.
- The `design/` submodule is read-only in code repos. A hook enforces this.
- Code repos work only on `work/<project>`. Commit and push there freely; never push to main. Main changes only by the squash merge at step 17.
- Code repos start only from a system design the System designer approved, by their own review or comment on the design PR.
- Only the System designer and product management have write access to the design repo.
- Code is built only from a plan with `status: approved`, and never past an `open` finding or a design decision this repo has not taken as a design update.
- Every design decision reaches the system design before the code PR opens.
- `prd.md` changes only with product management's approval.
- The design PR merges once per project, after every affected subsystem's code PR is open with a passing conformance check, and before any code PR merges.

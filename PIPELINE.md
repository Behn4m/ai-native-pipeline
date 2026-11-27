# Pipeline rulebook

The system design repo is the single source of truth. Code repos implement against it and never change it. Every gap found during implementation goes to a human; agents never code around it. Every decision reaches the system design before the code merges.

## Terms

| Term | Means | Lives in |
|---|---|---|
| Product | What the product does now | `prd.md` and the system design on design main |
| Project | A new update to `prd.md`, handed to the development teams. Every design change belongs to a project. | `design/<project>` branch, one design PR, one Linear project, `work/<project>` in each code repo |
| Milestone | A delivery stage within a project | Linear milestone (one Linear issue per code repo); listed in the design PR |

## Roles

| Role | Where | Does |
|---|---|---|
| Product management (human) | Linear, design repo | Scopes, decides findings, gives green light, applies design suggestions, confirms merges. |
| Design session (agent) | Design repo | The only agent that edits system design docs. Writes the system design. |
| Implementation session (agent, one per code repo) | Code repo | Writes the subsystem spec, plan and code. Reads design through the `design/` submodule only. Records findings and proposes design changes. |
| Reviewer (independent subagent) | Code repo | Checks the plan (step 5) and the finished code (step 13) against the system design. Never saw them being written. |

## Steps

| # | Step | Owner | Input | Output | Gate |
|---|---|---|---|---|---|
| 1 | Project scope | Human | Need | `prd.md` change on `design/<project>`, Linear project with milestones | |
| 2 | System design | Design session | `prd.md` change | Design branch, updated system design docs, design PR stating the decision | |
| 3 | Subsystem spec | Implementation session | Design branch | `work/<project>` branch, `docs/spec.md` | |
| 4 | Implementation plan | Implementation session | `docs/spec.md` | `docs/subsystem-design.md`, `docs/plan.md` | |
| 5 | Verify plan | Reviewer | Spec, plan, design, `prd.md` | `.pipeline/verify-report.md` with deviations | Must pass |
| 6 | Green light | Human | Verify report | Plan `status: approved`, or revise | Human |
| 7 | Build | Implementation session | Approved plan, decided findings | Code committed task by task on `work/<project>` | Plan approved, no blocking findings |
| 8 | Verify on simulation | Implementation session | Code, project ACs, regression tests | `.pipeline/test-report.md` | |
| 9 | Verify on real scenario | Human and implementation session | Code, project ACs | `.pipeline/test-report.md` | |
| 10 | Review diff | Human | Diff and reports | Go, or back to step 7 | Human |
| 11 | Findings sync | Implementation session | Findings archive | Design PR suggestions (decided), issues or known issues (open) | |
| 12 | Apply design suggestions | Human | Design PR suggestions | Design branch updated; `/pipeline:spec` rerun | Human |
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

One design PR serves every affected subsystem, so it merges once: after every subsystem in its "Affected subsystems" checklist has an open code PR with a passing conformance report against the current design branch head. A subsystem that finishes early waits with its code PR open. If the design branch moves after a subsystem's conformance check (for example, another subsystem's cross-system decision was applied), that subsystem reruns `/pipeline:spec` and `/pipeline:verify-design` before the gate.

### Project 0: baseline

Every project changes an existing system design, so the design must have a starting point.

- **New product:** design main starts as the scaffold templates. The first project's `prd.md` change and step 2 write the whole system design.
- **Existing product:** before the first project, the design session runs `/pipeline:baseline` in the design repo on `design/baseline`. It reads the code repos (read-only) and drafts all five system design docs as the product is today. The baseline design PR lists, for every ID, the code it was read from, plus mismatches (where producer and consumer of an interface disagree, or code contradicts its docs) and open questions. It never guesses.
- The baseline changes no code, so it merges after human review, without code PRs or the once-per-project gate. Each mismatch becomes the first project or a known issue in Linear; the baseline keeps describing the code as it is.
- The baseline's ACs describe tested existing behaviour, so every later project treats them as regression ACs.
- Code repos are set up after the baseline merges, citing the `CMP-` IDs it defined.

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

| Scope | Means | Path to the system design |
|---|---|---|
| `local` | Only this subsystem's behaviour is affected. | Batched. Synced to the system design at step 11, before the PR. |
| `cross-system` | It touches an interface (`DF-`), a shared constraint (`CON-`), a component another subsystem owns, or another subsystem's acceptance criteria. | Immediately. Build on the affected task waits until the system design is updated, so every subsystem complies. |

### Lifecycle

| Status | Set by | Means |
|---|---|---|
| `open` | `/pipeline:finding` | Raised, waiting for a human decision. |
| `decided` | Human | Decision written in the finding. |
| `synced` | `/pipeline:findings-sync` | Sent to the design PR as a suggestion, or reported as an issue or known issue. |
| `applied` | `/pipeline:spec` | The decision is on the design branch and in this repo's spec. |
| `closed` | `/pipeline:merge` | The design PR with the decision is merged. |

### Flow

1. The agent raises the finding and pauses the affected task.
2. You decide and write the decision in the finding.
3. **Local finding:** the build continues and implements the decision. The decision reaches the system design at step 11.
4. **Cross-system finding:** run `/pipeline:findings-sync` now, apply the suggestion on the design PR, rerun `/pipeline:spec`, then continue the build. Other subsystems are warned at session start that the system design moved and rerun their spec.
5. **At step 11**, every decided finding becomes a suggestion on the design PR. Every open finding becomes either a GitHub issue in the design repo or a known issue in the code PR description; you choose per finding. A design repo issue is resolved by a later project, that is, a `prd.md` change.
6. **At step 13**, the reviewer checks that the code matches the updated design and that every decision is in it.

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
- An existing product enters the pipeline through one baseline (Project 0) before its first project. The baseline describes the code as it is and changes no code.
- New IDs take the next number free on design main and on every open `design/*` branch. IDs are never renumbered or reused; removed ones are marked retired.
- Interfaces are defined only in `dataflow.md`. A spec that needs a new or changed interface raises a cross-system finding.
- The `design/` submodule is read-only in code repos. A hook enforces this.
- Code repos work only on `work/<project>`. Commit and push there freely; never push to main. Main changes only by the squash merge at step 17.
- Code is built only from a plan with `status: approved`, and never past an `open` finding or an unapplied cross-system decision.
- Every decision reaches the system design before the code PR opens.
- The design PR merges once per project, after every affected subsystem's code PR is open with a passing conformance check, and before any code PR merges.

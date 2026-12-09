# CLAUDE.md: <repo name>

## Subsystem

- **Subsystem:** <frontend / backend / app / hw / ...>
- **Owned components:** <CMP IDs from design/components.md>
- **Task manager project:** <link>

## Rules

- `design/` is the read-only system design submodule. When a task needs design context, read `design/CLAUDE.md` from the design commit used by that task. If the task selects a new design commit, wait until it is pinned. Reuse design instructions already read at that commit in this session.
- Never define or change an interface. Interfaces live in `design/dataflow.md`. If one is missing or wrong, run the `finding` step.
- Never code around a gap, contradiction or wrong assumption. Run the `finding` step and pause the affected task.
- Work only on `work/<project>`. Skills commit and push there; never push to main. Main changes only at step 17 (the `merge` step, squash).
- Build only from a plan with `status: approved` in `docs/plan.md`, never past an `open` finding, and never past a design decision this repo has not taken as a design update (the `spec` step).
- Pipeline documents:
  - `docs/spec.md`: subsystem spec (step 3)
  - `docs/subsystem-design.md`, `docs/plan.md`: implementation plan (step 4)
  - `.pipeline/`: verify report, test reports, conformance report
  - `.pipeline/findings/`: findings archive, a worktree of the `pipeline/findings` branch. Ignored by code branches; commit there with `git -C .pipeline/findings`. Attached automatically at session start.
- Use the pipeline skills for each step. Use the installed agent entry point for the named skill.

## Build and test

- **Build:** <command>
- **Unit tests:** <command>
- **Lint:** <command>
- **Simulation:** <command or procedure>

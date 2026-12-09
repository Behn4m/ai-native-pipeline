# CLAUDE.md: <repo name>

## Subsystem

- **Subsystem:** <frontend / backend / app / hw / ...>
- **Owned components:** <CMP IDs from design/components.md>
- **Task manager project:** <link>

## Rules

- `design/` is the read-only system design submodule. At the start of every code-repo pipeline step, read the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Before the first spec, use the current checked-out commit of the design submodule. Reuse rules already read at that SHA in this session. The `spec` step checks approval and pins the selected design before reading its rules.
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

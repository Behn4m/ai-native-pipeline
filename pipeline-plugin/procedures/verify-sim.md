# Verify in simulation

Inputs: the absolute pipeline root supplied by the entry point. Gather any required details from the user or repo as described below.

When calling the `finding` step, invoke its installed skill if this agent can invoke skills. Otherwise read and follow `procedures/finding.md` under the same pipeline root.

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

Run in a **code repo**.

1. The working tree must be clean (everything committed) so the report names a real commit. If not, stop and tell the human to finish `build`.
2. Take the project ACs marked sim or both from `docs/spec.md` and their tests from the plan's Test mapping.
3. Run the simulation from CLAUDE.md for each, and run the full automated test suite for the regression ACs.
4. Fill `.pipeline/test-report.md` from `<pipeline-root>/templates/test-report.md` with `level: sim` and `commit:` = `git rev-parse HEAD`. Increment `attempt` if a sim report for this commit's work already exists.
5. Commit `.pipeline/test-report.md` (`test: sim attempt <n>`) and push. Commit every attempt, passing or not.
6. Classify every failure:
   - **implementation**: go back to `build` for that task.
   - **design**: run the `finding` step and stop.
   - **environment**: fix the setup and rerun.
7. A failing regression test is classified the same way. If the same AC fails on attempt 3, run the `finding` step and stop.
8. When all pass, report and tell the human to run `verify-real`.

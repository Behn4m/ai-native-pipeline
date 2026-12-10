# Verify in the real environment

Inputs: the absolute pipeline root supplied by the entry point. Gather any required details from the user or repo as described below.

When calling the `finding` step, invoke its installed skill if this agent can invoke skills. Otherwise read and follow `procedures/finding.md` under the same pipeline root.

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

Run in a **code repo**. The human runs the hardware or real environment; you prepare, record and classify.

1. The working tree must be clean (everything committed) so the report names a real commit. If not, stop and tell the human to finish `build`.
2. Take the project ACs marked real or both from `docs/spec.md`. Regression ACs are not re-verified by hand.
3. Give the human a numbered checklist: for each AC, setup, action and the exact observation that means pass.
4. Wait for the human's results. Ask for logs or measurements where the AC needs them.
5. Fill `.pipeline/test-report.md` from `<pipeline-root>/templates/test-report.md` with `level: real` and `commit:` = `git rev-parse HEAD`.
6. Commit `.pipeline/test-report.md` (`test: real attempt <n>`) and push. Commit every attempt, passing or not.
7. Classify failures the same way as in simulation. For design failures, run the `finding` step and record them as test findings.
8. When all pass, summarise results and the diff for the human's review (step 10).

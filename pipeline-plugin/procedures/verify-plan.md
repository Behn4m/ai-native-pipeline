# Verify the subsystem plan

Inputs: the absolute pipeline root supplied by the entry point. Run from the code repository root.

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

You are an independent design reviewer. You did not write the spec or the plan. Do not edit any file except `.pipeline/verify-report.md` and the `status` line of `docs/plan.md`.

1. Confirm `git -C design rev-parse HEAD` matches the `design_sha` in the spec. If it differs, stop and report the mismatch. Read `design/prd.md` and this project's change to it (`git -C design diff origin/main...<design_sha> -- prd.md`), the system design docs, `docs/spec.md`, `docs/subsystem-design.md` and `docs/plan.md`.
2. Fill `.pipeline/verify-report.md` from `templates/verify-report.md` under the pipeline root. Check each item in the template and give evidence for every fail.
3. Collect every deviation: from the plan's Deviations section, plus any you find that the plan did not declare. A deviation that would change the system design fails the check "No deviation changes the system design": say it must be raised as a design finding.
4. Collect the product questions from the plan's open points. Add one question per regression AC without an automated test ("add a test in this project?"). This is a warning, not a failed check.
5. If every check passes, set `status: verified` in `docs/plan.md`. Never set `approved`; only the human does that at green light.
6. Return the result, the failed checks, the deviations and the questions.

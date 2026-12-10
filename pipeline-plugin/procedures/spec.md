# Derive or update a subsystem spec

Inputs: `subsystem`, `branch` (the design branch), and the absolute pipeline root supplied by the entry point. If an input is missing, ask before proceeding. Run from the code repository root. Treat the design files as read-only.

When calling the `finding` step, invoke its installed skill if this agent can invoke skills. Otherwise read and follow `procedures/finding.md` under the same pipeline root.

0. Confirm the System designer approved the design before changing any checkout or branch. Use `git -C design remote get-url origin` to find the GitHub owner and repo (strip a trailing `.git`), then run `gh pr list -R <owner/repo> --head <branch> --state open --json number,url,isDraft`. Proceed only if exactly one open PR matches and its `isDraft` is false. Stop if the PR is a draft, is missing or ambiguous, or the check fails.
1. Run `scripts/design-state.sh <branch>` from the pipeline root, with the code repository as the working directory. Pass the branch as a single argument. The script checks for local edits inside `design/` before fetching and fast-forwarding. On failure, stop and report the reason.
2. Create or switch to `work/<project>`, using code repo `main` as the base when the branch is new. The project is the design branch without the `design/` prefix. Do not recurse into the submodule when switching the code branch. Copy the SHA from the script's `design_sha=<sha>` output verbatim into the spec header and record the input branch as `design_branch`.
3. Use the pinned design commit for all design context. Read the design rules with `git -C design show <design_sha>:CLAUDE.md` and read the design documents relevant to the subsystem. Reuse any of these files already read at the same commit in this session. Run `git -C design diff origin/main...<design_sha>` once and use it to identify changed design IDs and project acceptance criteria. Stop if the diff fails.
4. Fill `docs/spec.md` from `templates/spec.md` under the pipeline root:
   - Task manager project: set `task_project` from the **Task manager project** line in the code repo’s root `CLAUDE.md`.
   - Owned components: the CMP IDs owned by the requested subsystem.
   - Responsibilities: trace to UF steps.
   - Interfaces: cite DF IDs only. Never define or extend one.
   - Constraints: only the CON IDs that apply to this subsystem.
   - Acceptance criteria: of the non-retired AC IDs that name this subsystem, those added or changed in the diff above are **project ACs**; the rest are **regression ACs**. A regression AC with no automated test is an open point for the plan.
   - Design diff impact: what the changes above mean for this subsystem. "None" if nothing.
5. If the system design is missing something this subsystem needs, contradicts itself, or rests on a wrong assumption, run the `finding` step for each problem, passing the branch and SHA selected by this run, then stop before publishing the spec.
6. Run `scripts/attach-findings.sh` from the pipeline root, with the code repository as the working directory. If it reports `unreachable`, say in the report that findings could not be checked. If an archive exists, then for every `decided` design finding of this project whose decision commit is in the design commit above (`git -C design merge-base --is-ancestor <decision sha> <design_sha>`):
   - Set `status: applied`.
   - Never close its issue: the System designer closes it after their system-level check (the `verify-system` step, step 11).
   - A duplicate finding is applied when its original's decision commit is in this design version; its issue is already closed.
   - If an issue you marked applied has been reopened, set the finding back to `open` and tell the human.
   Commit and push the archive.
7. Commit `docs/spec.md` and the `design` submodule pointer on `work/<project>` (`spec: <project> @ <design_sha short>`) and push, with `-u` the first time.
8. If `docs/plan.md` exists (a design update during the project, step 12): update its `design_sha` and replace any finding text it relies on with the design IDs that now carry it. If the update changes something the plan maps, set the plan's `status: draft` and tell the human to rerun the `verify-plan` step and give green light again for the affected tasks. Commit and push.
9. Report the spec summary, findings now applied, plan changes, and any open points. Use the repo artifacts above for the handoff. Leave verification reports to their own steps. Do not start the plan.

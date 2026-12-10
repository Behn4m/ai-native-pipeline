# Merge a subsystem PR

Inputs: the absolute pipeline root supplied by the entry point. Gather any required details from the user or repo as described below.

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

Run in a **code repo**, only after the design PR was approved (step 15: an approving review by the role holder who did not open it, or one person's explicit confirmation if they hold both roles) and merged (step 16).

1. Confirm the design PR is merged into design main. If not, stop: the design PR merges first, once every affected subsystem's code PR is open.
2. Run `git -C design fetch` and check out design main in the submodule.
3. Check that design main has the design branch content this repo was built against. Squash merges rewrite commits, so compare content, not ancestry. With `<sha>` = `design_sha` from `docs/spec.md`: `base=$(git -C design merge-base <sha> origin/main)`, `files=$(git -C design diff --name-only $base <sha>)`, then `git -C design diff --quiet <sha> origin/main -- $files`. If it reports differences, stop and show `git -C design diff --stat <sha> origin/main -- $files`: either the spec is stale or design main changed files this project touched since. The human decides whether to rerun `spec` and `verify-design`.
4. Commit the submodule update on `work/<project>` and push.
5. Ask the human for explicit confirmation, then squash-merge the code PR.
6. Run `<pipeline-root>/scripts/attach-findings.sh`. If it reports `unreachable`, stop before closing findings. Every design finding of this project must already be `closed` from the System designer's closures (`findings-sync`); if one is not, stop and tell the human. Leave `synced` open findings as they are; their issue or known issue tracks them.
7. Report the merge and remind the human to close the work items in the task manager.

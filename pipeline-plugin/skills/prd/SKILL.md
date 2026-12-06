---
description: Review a new product's first prd.md once the human says it is ready, open its PR, and merge it after approval. Run in the design repo. Use when the human says the first PRD is ready for review, or that its PR is approved.
---

Run in the **design repo**, for the product's first PRD only. `git fetch -q origin`. If `components.md` on `origin/main` no longer holds the scaffold's `<name>` placeholder, stop: the product has a system design, and changes to `prd.md` belong to a project (`design/<project>`).

Product management owns the content. Never invent requirements, users, numbers or limits.

## Ready for review

1. Switch to branch `prd/initial` (create it from `origin/main`, keeping the human's edits). Read `prd.md`.
2. Review it: every section is filled, nothing contradicts, scope says what is in and out, and every acceptance criterion is observable, pass/fail, with a number where it needs one. List the problems and questions. If any blocks the design, stop until the human has answered or edited.
3. Number the acceptance criteria without changing their meaning: a table with `ID` (AC-001...), `Criterion`, `Verified by` (sim / real / both) and `Subsystems` (`TBD`, which means not designed yet; step 2 fills it). Ask for "Verified by" where the human has not said.
4. Show the diff and ask for confirmation. Then commit, push, and open a PR to `main`, not a draft, titled `PRD: <product>`. The body says it is the first PRD; the design PR template does not apply.
5. Report the PR link and who must approve it: whichever of product management and the System designer did not open it. If one person holds both roles, they approve by telling you to merge. If developers are named as author, stop: only design repo writers open this PR.

## Approved

1. Read the PR: `gh pr view <number> --json state,mergeable,headRefOid,author,reviews`. Merge only if it is open, mergeable, and the latest approving or change-requesting review by the other role holder (People in `CLAUDE.md` on `origin/main`, not the PR author) is `APPROVED` on the head commit (the review's `commit.oid` equals `headRefOid`). Check this even when GitHub does not enforce it: on a free plan `main` may be unprotected. If one person holds both roles, GitHub has no second approver: ask for explicit confirmation instead. A comment is not an approval. Never approve it yourself.
2. Merge the version you checked: `gh pr merge <number> --squash --match-head-commit <headRefOid>`. Never use `--admin` to get past a block.
3. Report the merge, and the next step: create the project in the task manager, create branch `design/<project>` from `main`, and run `/pipeline:design <project>`.

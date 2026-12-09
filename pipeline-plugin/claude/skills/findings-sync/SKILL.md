---
description: Read the state of this repo's design finding issues into the findings archive, at any time; and at step 11, check that every design finding is decided and report open local findings as design repo issues or known issues. Run in a code repo.
argument-hint: [F-xxx | all]
disable-model-invocation: true
allowed-tools: Bash(git -C .pipeline/findings *) Bash(git -C design *) Bash(gh issue *) Bash(gh api *)
---

Start by reading the design rules with `git -C design show <design_sha>:CLAUDE.md`, using the SHA in `docs/spec.md`. Reuse the rules if already read at that SHA in this session.

Run in a **code repo**. You never edit the design repo's files and never decide anything. Only design-branch commits and issue closures by the System designer or product management decide; comments decide nothing.

Scope: $ARGUMENTS (empty or `all` = every finding of this project; `F-xxx` = that finding only).

## 1. Collect

1. Run `${CLAUDE_PLUGIN_ROOT}/scripts/attach-findings.sh`. If it reports `unreachable`, stop and tell the human.
2. Project = `design_branch` in `docs/spec.md` without the `design/` prefix. Read every finding in `.pipeline/findings/<project>/` in scope. Skip `synced` and `closed`.
3. Design repo = `git -C design remote get-url origin`. Run `git -C design fetch -q origin`.

## 2. Design findings: read issue state

For each finding with scope `design` (issue = `synced_to`; if there is none yet, open it as `/pipeline:finding` step 3 does and go to the next):

Read the issue: `gh api repos/<owner>/<repo>/issues/<number> -q '{state,state_reason,closed_by:.closed_by.login}'`. A `duplicate` or `not_planned` closure counts only if `closed_by` is the System designer or product management named under People in `CLAUDE.md` on the design repo's `main` (`git -C design show origin/main:CLAUDE.md`; compare ignoring case).

| Issue state | Finding becomes |
|---|---|
| Open, and a commit on the design branch references it (`git -C design log origin/<design_branch> --grep '#<number>\b'`) | `decided`. Write under Decision: the commit SHA, its author and what the design now says. If the Suggestion changes `prd.md`, a commit to `prd.md` must reference the issue too; until then it stays `open`. |
| Open, no such commit | stays `open`; list it as waiting for the System designer |
| Closed as `duplicate` by either of the two | `decided`: "duplicate of #<original>", with the reason. It follows the original issue: its task waits until the original is decided and in this repo's design version. |
| Closed as `not planned` without those labels by either of the two | `closed`, with the reason under Decision. The task follows the design as it is. If the reason says it is an implementation choice, set scope `local` and status `open`, and ask product management to decide it. |
| Closed as completed by the System designer, with a row for the issue in `verification/<project>.md` on the design branch | `closed`, outcome resolved. If the finding is not `applied` yet, tell the human to take the design update (step 12). |
| Closed as `not planned` with label `deferred` or `known-issue` by the System designer, with a row in `verification/<project>.md` | `closed`, outcome deferred (to the named project) or known issue, with the reason. A known issue is listed in the code PR. |
| Closed as completed, or as deferred or known issue, by anyone else or without a row in `verification/<project>.md` | does not count: treat it as open and tell the human |
| Closed as `duplicate` or `not planned` by anyone else | does not count: treat it as open and tell the human |
| Reopened by anyone, while the finding is `decided` or `applied` | back to `open`; tell the human which task pauses again |

## 3. Step 11 only: the findings check

Run this part when the human asks for step 11 (implementation is done).

- Every `design` finding must be `closed` (a duplicate follows its original). If any is not, stop: list them with their issue links; an `open` one waits for the System designer's decision, a `decided` or `applied` one for their system-level check (`/pipeline:verify-system`).
- For each `open` **local** finding, show the human its summary and ask: **design repo issue** or **known issue**? Ask in one message for all of them.
  - Issue: `gh issue create -R <design-repo> --title "[<repo>#F-xxx] <title>" --body <finding content>`, then `gh issue edit <url> --add-label finding --add-label project:<project>`. Set `synced_to: <issue URL>`.
  - Known issue: set `synced_to: known issue in code PR`. `/pipeline:pr` lists it in the PR description.
  - Set `status: synced`.

## 4. Record and report

1. Commit and push the archive: `git -C .pipeline/findings commit -am "Sync <project> findings"`, then push.
2. Report a table: finding, scope, status, issue.
3. Tell the human what's next: a `decided` design finding reaches this repo when it takes the design update (`/pipeline:spec <subsystem> <design_branch>`, step 12), now or when progress allows; a task blocked by it takes it first. That run marks it `applied`; the System designer closes the issue after their system-level check.

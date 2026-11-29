---
description: Read design finding decisions from the design PR into the findings archive, at any time; and at step 11, check that every design finding is decided and report open local findings as design repo issues or known issues. Run in a code repo.
argument-hint: [F-xxx | all]
disable-model-invocation: true
allowed-tools: Bash(git -C .pipeline/findings *) Bash(git -C design *) Bash(gh pr *) Bash(gh issue *) Bash(gh api *)
---

Run in a **code repo**. You never edit the design repo's files. The System designer decides design findings on the design PR; this skill records what they decided.

Scope: $ARGUMENTS (empty or `all` = every finding of this project; `F-xxx` = that finding only).

## 1. Collect

1. Run `${CLAUDE_PLUGIN_ROOT}/scripts/attach-findings.sh`. If it reports `unreachable`, stop and tell the human.
2. Project = `design_branch` in `docs/spec.md` without the `design/` prefix. Read every finding in `.pipeline/findings/<project>/` in scope. Skip `synced`, `applied` and `closed`.
3. Find the design PR: `git -C design remote get-url origin`, then `gh pr list -R <design-repo> --head <design_branch> --json number,url`. No PR: stop and tell the human.

## 2. Design findings: record decisions

For each `open` finding with scope `design`:

1. If it has no thread on the design PR (`synced_to` empty), post it as `/pipeline:finding` step 3 does, and skip to the next.
2. The decision is a **commit on the design branch** that cites the finding (`git -C design fetch -q origin && git -C design log origin/<design_branch> --grep '<repo>#F-xxx'`). Only the System designer and product management can push there, so the commit itself is the decision; replies on the PR are discussion only. It may apply the suggestion or cover the gap another way.
3. If there is such a commit: write the decision under Decision (what the design now says, the commit SHA and author) and set `status: decided`. A suggestion that changes `prd.md` needs a commit to `prd.md` by product management.
4. If there is none, leave it `open` and list it as waiting.

## 3. Step 11 only: the findings check

Run this part when the human asks for step 11 (implementation is done).

- Every `design` finding must be `decided` or later. If any is `open`, stop: list them and tell the human they wait for the System designer on the design PR.
- For each `open` **local** finding, show the human its summary and ask: **design repo issue** or **known issue**? Ask in one message for all of them.
  - Issue: `gh issue create -R <design-repo> --title "[<repo>#F-xxx] <title>" --body <finding content> --label finding`. Set `synced_to: <issue URL>`.
  - Known issue: set `synced_to: known issue in code PR`. `/pipeline:pr` lists it in the PR description.
  - Set `status: synced`.

## 4. Record and report

1. Commit and push the archive: `git -C .pipeline/findings commit -am "Sync <project> findings"`, then push.
2. Report a table: finding, scope, status, where it is.
3. Tell the human what's next: if a decided design finding is not yet in this repo's spec, take the design update now or when progress allows (`/pipeline:spec <subsystem> <design_branch>`, step 12); a task blocked by it must take it first. That run marks the findings `applied`.

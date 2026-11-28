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

1. Read its thread on the design PR (`synced_to`). If it has no thread, post it as `/pipeline:finding` step 3 does, and skip to the next.
2. If the System designer decided (approved the suggestion, committed it, or wrote another way to cover the gap), and product management approved when the suggestion changes `prd.md`: write the decision under Decision, quoting the design text now on the design branch, and set `status: decided`.
3. If not decided yet, leave it `open` and list it as waiting.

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

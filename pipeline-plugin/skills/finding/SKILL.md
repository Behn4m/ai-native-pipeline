---
description: Record a finding (gap, contradiction or wrong assumption in the system design) in the findings archive, post design findings to the design PR as a review, and pause the affected task. Use whenever the system design is missing something, contradicts itself or is wrong, instead of coding around it. Usable at any step in a code repo.
allowed-tools: Bash(git worktree *) Bash(git fetch *) Bash(git -C .pipeline/findings *) Bash(git -C design *) Bash(git check-ignore *) Bash(gh pr *) Bash(gh api *)
---

Never work around a design problem. Record it and pause.

## 1. Make sure the archive is attached

The archive is the branch `pipeline/findings`, checked out as a worktree at `.pipeline/findings/`. Run `${CLAUDE_PLUGIN_ROOT}/scripts/attach-findings.sh`; it attaches the archive or updates it.

- `none`: no archive exists yet. Create it: `git worktree add --orphan -b pipeline/findings .pipeline/findings`, then commit an empty README there and `git -C .pipeline/findings push -u origin pipeline/findings`.
- `unreachable`: stop and tell the human the archive could not be reached.

Confirm `git check-ignore .pipeline/findings` succeeds. If not, stop and tell the human to add `.pipeline/findings/` to `.gitignore`.

## 2. Write the finding

1. `git -C .pipeline/findings pull --rebase`.
2. Project = `design_branch` in `docs/spec.md` without the `design/` prefix.
3. Pick the next free ID in `.pipeline/findings/<project>/` (F-001, F-002, ...).
4. Fill `.pipeline/findings/<project>/F-xxx.md` from `${CLAUDE_PLUGIN_ROOT}/templates/finding.md` with `status: open`: IDs involved, evidence, impact, options, one recommendation. Leave Decision and Design change empty.
5. Set `scope`:
   - `design` if covering the gap changes a system design doc: an interface (DF), a constraint (CON), a component (CMP), a user flow (UF) or an acceptance criterion (AC), in any subsystem. This includes system-level test results that span subsystems.
   - `local` if only this repo's internals are affected and the system design stays as it is.
   Explain the choice under Scope reason.
   For `design`, fill **Suggestion**: the exact design change (file, section, new text) that would cover the gap, following the design repo's rules (no code, no history, names with IDs). If it changes `prd.md` (goal, scope or AC), say so: product management must approve too.
6. `git -C .pipeline/findings add <project>/F-xxx.md`, commit `F-xxx: <title>`, push.

## 3. Post design findings to the design PR

For a `design` finding only:

1. Find the design PR: `git -C design remote get-url origin`, then `gh pr list -R <design-repo> --head <design_branch> --json number,url`. No PR: stop and tell the human.
2. Check the PR's reviews and comments for the same gap from another repo. If one exists, post a reply on it that links this finding, instead of a new review.
3. Otherwise post a review comment starting `[<repo>#F-xxx] design finding:` with the summary, impact and the Suggestion. If the lines to change are in the PR's diff, use a GitHub `suggestion` block so the System designer can commit it in one click; otherwise give file, section and proposed text. Add "Needs product management approval" if the Suggestion changes `prd.md`.
4. Set `synced_to: <comment URL>`, commit and push the archive.

## 4. Pause and report

1. Stop work on the affected task. Do not edit code for it until the finding is decided. Other tasks may continue.
2. Tell the human the finding ID, scope, one-line summary, options and recommendation.
   - **local**: ask product management which option they choose. When they answer in this conversation, write it under Decision, set `status: decided`, commit and push. The build may continue and implement it.
   - **design**: say it is waiting for the System designer on the design PR (link). When it is decided there, `/pipeline:findings-sync` records the decision, and this repo takes the design update (`/pipeline:spec`) before the affected task continues.

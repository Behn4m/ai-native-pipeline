---
description: Step 3 of the pipeline, and step 12 whenever this repo takes a design update. Derive this code repo's subsystem spec (docs/spec.md) from a system design branch. Run in a code repo.
argument-hint: <subsystem> <design-branch>
arguments: [subsystem, branch]
disable-model-invocation: true
allowed-tools: Bash(git -C design *) Bash(git -C .pipeline/findings *) Bash(gh pr *) Bash(gh issue *)
---

Run in a **code repo**. `design/` is read-only.

- Subsystem: $subsystem
- Design branch: $branch

## Design state

The submodule was fetched and checked out at `$branch` before this skill loaded. Commit:

!`git -C design fetch -q origin && git -C design checkout -q $branch && git -C design pull -q --ff-only && git -C design rev-parse HEAD`

## Changes on $branch vs design main

!`git -C design diff origin/main...HEAD`

## Steps

0. Confirm the System designer approved this design: the design PR for `$branch` (find it with `git -C design remote get-url origin`, then `gh pr list -R <design-repo> --head $branch --json number,url,isDraft`) is open and **not a draft**. A draft design PR is not approved: stop, code repos start only from an approved design.
1. Create or switch to branch `work/<project>` (project = `$branch` without `design/`), from the code repo's main if new.
2. Record the commit above as `design_sha` and `$branch` as `design_branch` in the spec header.
3. Read `design/CLAUDE.md`, then the changes above, then every system design doc that touches subsystem $subsystem.
4. Fill `docs/spec.md` from `${CLAUDE_PLUGIN_ROOT}/templates/spec.md`:
   - Owned components: the CMP IDs whose subsystem is $subsystem.
   - Responsibilities: trace to UF steps.
   - Interfaces: cite DF IDs only. Never define or extend one.
   - Constraints: only the CON IDs that apply to this subsystem.
   - Acceptance criteria: of the non-retired AC IDs that name this subsystem, those added or changed in the diff above are **project ACs**; the rest are **regression ACs**. In the product's first project (`git -C design show origin/main:components.md` still holds the scaffold's `<name>` placeholder) all of them are project ACs. A regression AC with no automated test is an open point for the plan.
   - Design diff impact: what the changes above mean for this subsystem. "None" if nothing.
5. If the system design is missing something this subsystem needs, contradicts itself, or rests on a wrong assumption, run `/pipeline:finding` for each problem you find, then stop.
6. Run `${CLAUDE_PLUGIN_ROOT}/scripts/attach-findings.sh`. If it reports `unreachable`, say in the report that findings could not be checked. If an archive exists, then for every `decided` design finding of this project whose decision commit is in the design commit above (`git -C design merge-base --is-ancestor <decision sha> HEAD`):
   - Set `status: applied`.
   - If its issue is still open, close it as completed with a comment `Applied in <repo> at design <sha short>; covered by <decision sha short>` (`gh issue close <url> --reason completed --comment ...`). Close only issues this repo opened, only for a decision commit that references the issue and is in this design version; never on your own judgment.
   - A duplicate finding is applied when its original's decision commit is in this design version; its issue is already closed.
   - If an issue you marked applied has been reopened, set the finding back to `open` and tell the human.
   Commit and push the archive.
7. Commit `docs/spec.md` and the `design` submodule pointer on `work/<project>` (`spec: <project> @ <design_sha short>`) and push, with `-u` the first time.
8. If `docs/plan.md` exists (a design update during the project, step 12): update its `design_sha` and replace any finding text it relies on with the design IDs that now carry it. If the update changes something the plan maps, set the plan's `status: draft` and tell the human to rerun `/pipeline:verify-plan` and give green light again for the affected tasks. Commit and push.
9. Report the spec summary, findings now applied, plan changes, and any open points. Do not start the plan.

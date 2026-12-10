# Record a finding

Inputs: the absolute pipeline root supplied by the entry point. Gather any required details from the user or repo as described below.

When called from another step with an explicit design branch and SHA, use those values. Otherwise select the design SHA from `docs/spec.md`. If neither the calling step nor a spec supplies the SHA, use the current commit of the initialized design submodule (`git -C design rev-parse HEAD`). Read the rules with `git -C design show <design_sha>:CLAUDE.md`. Reuse the rules if already read at that SHA in this session.

Never work around a design problem. Record it and pause.

## 1. Make sure the archive is attached

The archive is the branch `pipeline/findings`, checked out as a worktree at `.pipeline/findings/`. Run `<pipeline-root>/scripts/attach-findings.sh`; it attaches the archive or updates it.

- `none`: no archive exists yet. Create it: `git worktree add --orphan -b pipeline/findings .pipeline/findings`, then commit an empty README there and `git -C .pipeline/findings push -u origin pipeline/findings`.
- `unreachable`: stop and tell the human the archive could not be reached.

Confirm `git check-ignore .pipeline/findings` succeeds. If not, stop and tell the human to add `.pipeline/findings/` to `.gitignore`.

## 2. Write the finding

1. `git -C .pipeline/findings pull --rebase`.
2. Use the branch supplied by the calling step, or `design_branch` from `docs/spec.md`. If neither supplies a branch, use the current design branch from `git -C design branch --show-current`. The project is the branch name without the `design/` prefix. If no branch was supplied and the submodule is detached or on a branch outside `design/`, ask which project the finding belongs to.
3. Pick the next free ID in `.pipeline/findings/<project>/` (F-001, F-002, ...).
4. Fill `.pipeline/findings/<project>/F-xxx.md` from `<pipeline-root>/templates/finding.md` with `status: open`: IDs involved, evidence, impact, options, one recommendation. Leave Decision empty.
5. Set `scope`:
   - `design` if covering the gap changes a system design doc: an interface (DF), a constraint (CON), a component (CMP), a user flow (UF) or an acceptance criterion (AC), in any subsystem. This includes system-level test results that span subsystems.
   - `local` if only this repo's internals are affected and the system design stays as it is.
   Explain the choice under Scope reason.
   For `design`, fill **Suggestion**: the exact design change (file, section, new text) that would cover the gap, following the design repo's rules (no code, no history, names with IDs). If it changes `prd.md` (goal, scope or AC), say so: product management must commit that part.
6. `git -C .pipeline/findings add <project>/F-xxx.md`, commit `F-xxx: <title>`, push.

## 3. Open a design repo issue for design findings

For a `design` finding only:

1. Design repo = `git -C design remote get-url origin`. System designer = the `@login` on the "System designer" line in the pinned design rules. If it is missing, stop and tell the human.
2. Open one issue for this finding, even if a similar one exists; the System designer closes duplicates. If you see a related open issue, link it in the body.
   - Title: `[<repo>#F-xxx] <title>`
   - Body: the problem, evidence, impact, options, recommendation and the Suggestion (file, section, new text). Add "Needs product management: changes prd.md" if it does. End with `@<system designer> design finding for <project>`.
   - Create it, then label and assign it in a second step, because GitHub drops labels set at creation by anyone without write access: `gh issue create -R <design-repo> --title ... --body ...`, then `gh issue edit <url> --add-label finding --add-label project:<project> --add-assignee <system designer>`. Developers need triage access there. The labels already exist; if labelling fails, keep the issue and tell the human.
3. Set `synced_to: <issue URL>` in the finding, commit and push the archive.

## 4. Pause and report

1. Stop work on the affected task. Do not edit code for it until the finding is decided. Other tasks may continue.
2. Tell the human the finding ID, scope, one-line summary, options and recommendation.
   - **local**: ask product management which option they choose. When they answer in this conversation, write it under Decision, set `status: decided`, commit and push. The build may continue and implement it.
   - **design**: say it is waiting for the System designer on the issue (link). Comments on the issue decide nothing. It is decided by a design-branch commit that references the issue, or by the System designer closing it as `duplicate` or `not planned`; `findings-sync` records which. A decided issue is closed only by the System designer, after their system-level check at step 11.

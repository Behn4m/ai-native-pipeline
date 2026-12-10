# Changelog

Release history of the pipeline. Versions match `version` in [pipeline-plugin/.claude-plugin/plugin.json](pipeline-plugin/.claude-plugin/plugin.json).

## 0.6.0 — 2026-12-09

- Share all 16 pipeline skill procedures between Claude Code and Codex. The spec step checks design PR approval before updating the submodule and stops on a dirty checkout or a failed fast-forward.
- New design and code repositories include `AGENTS.md`. Setup verification checks for it on `main`.
- Agent-specific files live in `pipeline-plugin/claude/` and `pipeline-plugin/codex/`. Update existing Claude plugin installs to pick up the new paths.
- Claude Code and Codex hook configurations call the same session-start and design edit guard scripts.

## 0.5.0 — 2026-12-06

Setup is semi-automatic and works on any git host: the human creates repos and sets access, the agent checks it. Fixes N1 from the second HomeHub simulation, where `init-design` lowered the person running it from admin to write and then couldn't finish.

- `/pipeline:init-design` and `/pipeline:init-code` take the link of an empty repo the human created. They push the scaffold (and, for a code repo, the design submodule and the findings archive), then list the access to set with links to the GitHub settings pages, in a safe order. `--verify` reads access back and shows what each item should be and what it is; setup is done when the human confirms it. The agent never creates a repo or changes access, so it needs only write.
- Any git host. GitHub and GitLab access is read back; on another host the agent pushes with plain git and the human confirms each access item (`ASK` rows). The steps after setup still need GitHub. Shared host code is in `scripts/host.sh`.
- People are named by name, email and host login (`Name <email> @login`). The design repo's `CLAUDE.md` has a Developers table: developers can't change the design repo, so `/pipeline:init-code` prints the line a developer sends to the System designer or product management, who add it.
- `prd.md` is committed only by product management and the System designer, identified by the name and email under People; the System designer commits only the Subsystems column. The design session shows the subsystems and commits them only as the System designer. New `check-prd.sh` checks a design branch's `prd.md` commits before the design PR is pushed (N2).
- Only the System designer closes a decided design finding issue, after a system-level check at step 11 (new `/pipeline:verify-system`). They choose the test (paper, the code repos' test reports, an end-to-end run, or another) and the outcome: resolved, deferred to a later project, known issue, or not resolved (decided again). The test and outcome are recorded in `verification/<project>.md` by their commit; a closure counts only with that record. `/pipeline:spec` no longer closes issues when a repo takes a design update; the design PR merges only when every finding issue is closed (N4).
- Any task manager, not only Linear: `linear/` is now `task-manager/`, with project and work item templates for Linear, Jira, GitHub Projects or any other. One plan per code repo per project; each task names its milestone and work item, and `/pipeline:plan` takes work items as optional arguments. `init-code --linear` is now `--task-project` (N5).
- `/pipeline:build` checks whether the design branch moved past this repo's design version. If it did, tasks that map a changed ID wait until the repo takes the update; other tasks continue (N6).
- Step 15 is now the approving review on the design PR, by product management or the System designer, whoever did not open it, matching the ruleset on `main`. A chat confirmation counts only when one person holds both roles (N8).
- `--owner`, `--visibility` and `--name` are gone; they come from the repo link. `--design` takes the design repo's link.
- Fix: a relative `--dir` no longer gives a false `FAIL` for the design submodule.

## 0.4.0 — 2026-12-01

Set up a new product from scratch: design repo, first PRD and code repos.

- `/pipeline:init-design` creates and configures a product's design repo: scaffold, people, access, protected `main`, with a read-back check. On a free plan or a personal account it warns and continues without what GitHub doesn't support there. Scaffolds moved into the plugin so an installed plugin has them.
- `prd.md` starts as a few titles. `/pipeline:prd` reviews the first PRD when the human says it is ready, opens its PR and merges it after approval. A project's change is whatever `prd.md` says that the design does not reflect yet; `TBD` subsystems mark criteria that are not designed.
- Fix: `findings-sync` read an issue field `gh` does not have; it now reads who closed an issue from the GitHub API and compares it with the people in the design repo's `CLAUDE.md`.
- Fix: developers get triage access to the design repo, because read access can't label or assign finding issues. `/pipeline:design` creates the project label.
- `/pipeline:init-code` creates and configures a subsystem's code repo after the design is approved: scaffold, owned components, design submodule, findings archive, access and protection.
- Fix: hook paths are quoted, so an install path with spaces works.

## 0.3.0 — 2026-11-28

Fixes from the HomeHub simulation ([report](simulations/home-mvp/REPORT.md), [gaps](simulations/home-mvp/GAPS.md)).

- New human roles: **System designer** owns the system design, approves it at the end of step 2 by marking the draft design PR ready for review (code repos start only after that) and decides design findings; **developers** choose and name the code repos after the design is approved. Product management keeps `prd.md` and approves any change to it.
- Findings are `local` or `design`. A design finding becomes an issue in the design repo right away (labels `finding`, `project:<project>`, assigned to the System designer) with a suggested change. The System designer decides with a design-branch commit that references the issue, or by closing it as `duplicate` or `not planned`; comments decide nothing. Taking a design update closes the repo's referenced issues as completed with the SHA; a reopened issue reopens the finding. Approved changes are design updates that each code repo takes when its progress allows (step 12, now "Take design update"); a blocked task takes it first, and every repo is on the final design head before the merge gate. Step 11 is now a findings check. `/pipeline:findings-sync` reads the issue state. The design PR lists its project's finding issues.
- A plan deviation never changes the system design; anything that would is a design finding. Verify-plan checks it.
- Design docs name components with the ID beside them (Hub gateway `CMP-005`). `components.md` opens with a containment diagram, `userflow.md` and `dataflow.md` with one sequence diagram each; tables stay the contract.
- `/pipeline:design` offers a flow trace to the System designer; `/pipeline:spec` records every finding it finds before stopping and refreshes the plan after a design update.
- Code repos are created after the first system design is approved (README setup).
- Roles are set by GitHub access: only the System designer and product management have write access to the design repo. A design decision is a design-branch commit that references the finding's issue, or an issue closure by a design repo writer. Agents never commit a decision or close an issue on their own judgment. The design repo `CLAUDE.md` names the System designer and product management handles.
- Diagram labels for steps 2, 11 and 12 updated.
- `prd.md` describes the product; each project is a new update to it, handed to the development teams. Terms (product, project, milestone) defined in [PIPELINE.md](PIPELINE.md#terms). Milestones move to the Linear project and the design PR. Specs split project ACs (must pass in sim and real) from regression ACs (automated tests stay green). New IDs are allocated across main and all open design branches.
- Terminology: "System design" for the design repo, "Subsystem design" and "Subsystem spec" for code repos. `docs/detailed-design.md` is now `docs/subsystem-design.md`.
- Diagram updated to the 17 steps.
- Findings archive is attached automatically (new `attach-findings.sh`, run at session start and by every skill that reads findings), so fresh and shallow clones see open findings; skills stop if the archive can't be reached.
- Design PR merges once per project, after every affected subsystem's code PR is open with a passing conformance check; `/pipeline:pr` reports readiness on the design PR, `/pipeline:merge` checks design main by content (squash-safe), and the session-start hook reports a merged/deleted design branch.
- Code repos work on `work/<project>` from step 3; skills commit and push their outputs there (build after every task), reports record real commits, and step 14 only opens the PR.
- Added this changelog.

## 0.2.1 — 2026-10-25

- Renamed "domain" to "subsystem"; finding scopes are `local` and `cross-system`.

## 0.2.0 — 2026-10-24

- Findings archive on a `pipeline/findings` branch per code repo.
- New `/pipeline:findings-sync` and `/pipeline:verify-design` (conformance check).
- SessionStart hook warns about design changes and pending findings.
- Steps renumbered to 17.

## 0.1.1 — 2026-10-24

- `/pipeline:spec` takes the design branch and records it in the spec.

## 0.1.0 — 2026-10-23

- First release: rulebook, diagram, scaffolds, plugin and Linear templates.

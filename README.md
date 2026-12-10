# ai-native-pipeline

A pipeline for building products with AI coding agents. A system design repo is the single source of truth, each code repo has its own agent session, and humans make the decisions at defined gates.

## What this pipeline is

Agents write code fast, but on their own they drift. They make up interfaces, work around gaps without telling anyone, and grade their own work. This pipeline prevents that by giving every agent the same context and limits:

- **One source of truth.** A system design repo (`prd.md`, `components.md`, `dataflow.md`, `userflow.md`, `constraints.md`) describes the whole product. Only the System designer, product management and the design session they run can change it.
- **One agent per subsystem.** Each code repo (frontend, backend, app, HW…) has its own session, and sessions run in parallel. Every code repo includes the design repo as a read-only submodule. Agents read the design from the commit used by the task.
- **Spec before code.** Each agent turns the system design into a subsystem spec and a plan before it writes any code. An independent reviewer checks the plan against the system design.
- **Findings, not workarounds.** When an agent finds a gap or contradiction, it records it in a findings archive and pauses the affected task. A gap in the system design becomes an issue in the design repo with a suggested fix; the System designer decides by committing a design change or closing the issue as a duplicate or not planned, and each code repo takes the design update when its progress allows. Local gaps are decided in the repo. A reviewer checks the code matches the design before it merges.
- **Humans at the gates.** Product management sets the scope, owns `prd.md`, decides local findings, gives green light and approves the design PR for merge. The System designer approves the system design and decides design findings. Developers choose the code repos and run the sessions in them. GitHub access decides who holds which role. Agents do everything in between.
- **Same method everywhere.** The pipeline ships as a Claude Code plugin:
  - Skills fix the procedure for each step.
  - Templates fix the output format.
  - Hooks enforce the rules that must never break.

The full flow is in [diagrams/ai-native-development-pipeline.drawio](diagrams/ai-native-development-pipeline.drawio). The rules are in [PIPELINE.md](PIPELINE.md).

## Long-term use

| How often | What | Where |
|---|---|---|
| Once per machine | Install the plugin | Claude Code |
| Once per product | Create the design repo, write the first PRD, design it, create the code repos | [Start a product](#start-a-product) |
| Once per new subsystem | Create its code repo | [Create the code repos](#5-create-the-code-repos) |
| Every project | Run the loop: change `prd.md`, run skills, decide at gates | Design and code repos ([COOKBOOK.md](COOKBOOK.md)) |
| Every few projects | Improve the pipeline | This repo |

**Day to day**, you work in the design and code repos, not here. The skills carry the procedure, and your job is the gates: design approval, findings, green light, diff review, merge.

**Improve the pipeline** by treating this repo as a product:

- Review findings, revise loops and test failures every few projects.
  - A recurring kind of finding means a design template is missing a field.
  - A recurring deviation means a spec template or a constraint is unclear.
- When an instruction is ignored more than once, move it into a hook.
- Add a skill or template only when a manual step keeps repeating.
- Release through PRs: bump `version` in `pipeline-plugin/.claude-plugin/plugin.json` and add an entry to [CHANGELOG.md](CHANGELOG.md). Installs follow `main`, so merging a PR here publishes it; update a project's plugin between features, not in the middle of one.

**New contributors** read `PIPELINE.md` once and install the plugin. After that, the skills guide them.

## Start a product

Follow these in order. You create each repo on GitHub and set its access yourself; the command pushes the starting files, tells you exactly which access to set, reads it back and asks you to confirm it. It never creates a repo or changes access.

| # | Who | Command | Result |
|---|---|---|---|
| 1 | Everyone | install the plugin | `/pipeline:` commands available |
| 2 | Product management or System designer | create the repo, then `/pipeline:init-design` | Design repo with access and protection, confirmed |
| 3 | Product management | fill in `prd.md`, then `/pipeline:prd` | First PRD reviewed, approved and merged |
| 4 | System designer | `/pipeline:design <project>` | First system design, approved |
| 5 | Developers | create the repo, then `/pipeline:init-code` | One code repo per run |
| 6 | Developers | `/pipeline:spec` and on | The first project, built |

### 1. Install the plugin

Once per machine, in Claude Code:

```
/plugin marketplace add Behn4m/ai-native-pipeline
/plugin install pipeline@done-ai-native
```

Type `/pipeline:` to check that the commands are listed. You also need `git`, and the CLI of your git host: the [GitHub CLI](https://cli.github.com/) signed in with `gh auth login`, or the [GitLab CLI](https://gitlab.com/gitlab-org/cli) signed in with `glab auth login` (and `jq`).

**Git host.** The two `init` commands work on GitHub, GitLab or any other git host:

| Host | The `init` commands |
|---|---|
| GitHub | read access back and compare it with what it should be |
| GitLab | read access back; required approvals need GitLab Premium, otherwise they show as a warning |
| Any other git host | push with plain git; you confirm each access item yourself, because the host can't be read |

The steps after setup (design PR, finding issues, merges) still need GitHub.

**Recommended:** a GitHub organization with a developers' team, whose base permission is read or none, on a plan that can protect a private repo's branches. The two `init` commands check your account, list only the access it supports, and warn and continue for the rest:

| Account | What is missing |
|---|---|
| Free plan, private repo | Branches can't be protected: nothing stops a direct push to `main`, an unapproved merge, or deleting the findings archive. After upgrading, protect them and rerun the command with its check. |
| Personal account | No teams and no read-only role, so developers are not added. Anyone you add to the design repo can write, and the pipeline would accept their commits as design decisions. |

### 2. Create the design repo

Once per product.

1. Create an empty repo on GitHub (no README, licence or .gitignore), for example `<product>-design`. You become its admin.
2. Run `/pipeline:init-design`. It asks for the repo's link, the product name, the System designer and product management (each as `Name <email> @login`; the login is optional on a host without accounts) and the developers' team. Then it pushes the scaffold, with the product name and both people filled in, and the `finding` label.
3. It lists the access to set, with a link to each settings page on GitHub and GitLab, in a safe order: protect `main`, add the team, add the people. Set it, and say when it is done (GitHub's roles; on GitLab, Developer and Reporter):

   | Who | Access | Can |
   |---|---|---|
   | System designer, product management | write | change `prd.md` and the design, approve the design, decide findings |
   | Developers' team | triage | read, open issues, label and assign them; not push or approve a design |

   `main` is protected: pull requests only, with one approval when the two roles are held by two people, stale approvals dismissed, no force-push, no deletion.
4. It reads everything back and shows a table of what each item should be and what it is. Fix any `FAIL` row and it checks again. When all match, it asks you to confirm that this is the access you intend; a warning, such as you staying admin, needs its own yes. On a host it can't read, each item is an `ASK` row you confirm. It is safe to rerun.

The command needs only write access, so it can't lock you out. Keep your own role until the end; lowering yourself from admin to write is optional and last.

Write access is how the pipeline knows who holds the two roles. Organization owners and repo admins always have it too; the command names them. Invited people must accept before they have access.

Developers are listed in the design repo's `CLAUDE.md` by name, email and login, but they can't change it: each developer sends their line to the System designer or product management, who add it with a commit. `/pipeline:init-code` prints that line.

### 3. Write the first PRD

1. Product management fills in `prd.md`. It holds five titles only: Problem, Users, Goals, Scope, Acceptance criteria. Plain words are enough.
2. They say it is ready, or run `/pipeline:prd`, in a session in the design repo. The agent reviews it, asks about gaps, numbers the acceptance criteria with Subsystems `TBD` (not designed yet), shows the diff and opens a PR. It never invents content.
3. The other role holder approves the PR on GitHub. If one person holds both roles, they approve by telling the agent to merge.
4. They tell the agent it is approved. The agent checks the approval on the latest commit and merges.

### 4. Design the first project

1. Product management creates the project and its milestones in the task manager (Linear, Jira or any other) from [task-manager/project-template.md](task-manager/project-template.md).
2. The System designer runs `/pipeline:design <project>` in the design repo. The project's change is whatever `prd.md` says that the design docs don't reflect yet, so for a new product it is the whole PRD. The agent writes the design docs on `design/<project>` and opens a draft PR.
3. The System designer reviews it and approves it by marking the PR **Ready for review**. Code repos can't start before that.

### 5. Create the code repos

The developers decide which code repos the subsystems need and what they are called. For each one, a developer creates an empty repo on their git host and runs `/pipeline:init-code`. It asks for the repo's link, the design repo's link and branch, the subsystem, the developers' team, and the build and test commands. It stops if the design is not approved. Then it:

- pushes the scaffold, with the subsystem, its `CMP-` IDs (read from `components.md`) and the commands filled in;
- adds the design repo as the read-only `design/` submodule;
- creates the findings archive, branch `pipeline/findings`;
- lists the access to set: protect `main` (pull requests only) and the findings archive (no force-push, no deletion, no pull request rule), and give **write** to the developers' team (organizations);
- reads it back, shows what each item should be and what it is, and asks you to confirm it;
- prints the line the developer sends to the System designer or product management, to be added to the Developers table in the design repo;
- offers to post the repo on the design PR, so the System designer can fill the Repo column of `components.md`.

Run it again when a later project adds a subsystem. Fill any `<command>` left in the repo's `CLAUDE.md` before building.

### 6. Build the first project

1. Create one work item per code repo per milestone in the task manager from [task-manager/issue-template.md](task-manager/issue-template.md).
2. Continue at step 3 of [Run a project through the pipeline](COOKBOOK.md#run-a-project-through-the-pipeline): `/pipeline:spec <subsystem> design/<project>` in each code repo.

## Start the next project

Each later project is a new update to `prd.md`, handed to the development teams. Product management changes `prd.md` on branch `design/<project>`, and the project runs through every step of the [COOKBOOK](COOKBOOK.md#run-a-project-through-the-pipeline). There is no guided command for this change yet; `/pipeline:prd` covers the first PRD only.

## Run the pipeline in Claude Code or Codex

Use the repo listed for each command below. Both agents use the same [procedures](pipeline-plugin/procedures), scripts, and templates.

Run `verify-plan` and `verify-design` independently of the authoring conversation. Claude uses its forked reviewer. Start a fresh session for Codex and invoke the review skill from the work branch. Only the human can approve the plan.

### Install the Codex skills once per machine

From an accessible local pipeline checkout, link the skills into your user skills directory:

```sh
pipeline_root=/absolute/path/to/pipeline-plugin
mkdir -p ~/.agents/skills
for skill in "$pipeline_root"/codex/skills/*/SKILL.md; do
  skill_dir=$(dirname "$skill")
  ln -s "$skill_dir" "$HOME/.agents/skills/pipeline-$(basename "$skill_dir")"
done
```

Launch Codex in the repo for that step and invoke the skill by name using the commands below. Each skill resolves its symlink to find the shared pipeline files. Codex can also select `finding` or `prd` automatically when the request matches their descriptions. To use a different checkout in one repo, run the same loop for that checkout with the repo’s `.agents/skills/` as the destination. Override all pipeline skill links together and exclude those specific links via `.git/info/exclude`. If Codex shows both user-level and repo-level entries, choose the repo-level entries consistently. Keep the Codex checkout on the same pipeline revision as the installed Claude plugin when comparing runs.

If the Codex sandbox blocks a Git operation during `spec`, such as fetching into the design submodule, approve that operation when Codex asks or start the Codex CLI with `--approve-for-me` to use automatic approval review.

For an existing repo without `AGENTS.md`, tell Codex to read the code repo's `CLAUDE.md`. During `spec`, both agents read the design instructions from the approved commit after pinning it. Existing code repos can replace the legacy `@design/CLAUDE.md` import with the on-demand design instruction in the [current scaffold](pipeline-plugin/scaffolds/code-repo/CLAUDE.md).

### Enable Codex hooks in a code repo

Install the [Codex hook config](pipeline-plugin/codex/hooks/hooks.json) as `.codex/hooks.json` in each repo where you want the hooks. If the repo already has a hook config, merge the two hook definitions into it. Replace older copies of the pipeline hook definitions to pick up the new lookup. Trust the project and review and enable the hooks with `/hooks`.

The hook commands use the repo-local `pipeline-spec` link if it exists and otherwise use the machine-wide `pipeline-spec` link. Both links point to a checkout containing the same shared Bash scripts that Claude Code calls.

Both agents run `check-design.sh` at session start and `guard-design.sh` before their registered file-edit tools. The guard covers Claude's Edit, Write, MultiEdit and NotebookEdit and Codex's `apply_patch`. The edit guard requires `jq` and `realpath`. It blocks the edit and names the missing dependency if either is unavailable. Shell commands are outside the guard's scope. The shared `spec` procedure still checks the design checkout with `design-state.sh`.

Both agents use the same design submodule, spec template, `docs/spec.md`, `docs/plan.md`, and findings archive. Verification reports stay at the canonical `.pipeline/` paths.

## Commands

| Skill | Claude Code | Codex | Run in | Step |
|---|---|---|---|---|
| `init-design` | `/pipeline:init-design` | `$pipeline-init-design` | anywhere | setup |
| `prd` | `/pipeline:prd` | `$pipeline-prd` | design repo | setup |
| `design` | `/pipeline:design <project>` | `$pipeline-design <project>` | design repo | 2 |
| `init-code` | `/pipeline:init-code` | `$pipeline-init-code` | anywhere | after 2 |
| `spec` | `/pipeline:spec <subsystem> design/<project>` | `$pipeline-spec <subsystem> design/<project>` | code repo | 3, 12 |
| `plan` | `/pipeline:plan [work items]` | `$pipeline-plan [work items]` | code repo | 4 |
| `verify-plan` | `/pipeline:verify-plan` | `$pipeline-verify-plan` | code repo | 5 |
| `build` | `/pipeline:build` | `$pipeline-build` | code repo | 7 |
| `verify-sim` | `/pipeline:verify-sim` | `$pipeline-verify-sim` | code repo | 8 |
| `verify-real` | `/pipeline:verify-real` | `$pipeline-verify-real` | code repo | 9 |
| `finding` | `/pipeline:finding` | `$pipeline-finding` | code repo | any |
| `verify-system` | `/pipeline:verify-system <project>` | `$pipeline-verify-system <project>` | design repo | 11 |
| `findings-sync` | `/pipeline:findings-sync [scope]` | `$pipeline-findings-sync [scope]` | code repo | any, 11 |
| `verify-design` | `/pipeline:verify-design` | `$pipeline-verify-design` | code repo | 13 |
| `pr` | `/pipeline:pr` | `$pipeline-pr` | code repo | 14 |
| `merge` | `/pipeline:merge` | `$pipeline-merge` | code repo | 17 |

Steps are in [PIPELINE.md](PIPELINE.md#steps). Steps 1, 6, 10, 15 and 16 are human and have no command.

## Contents

| Path | Purpose |
|---|---|
| `PIPELINE.md` | Rulebook: roles, steps, gates, IDs |
| `COOKBOOK.md` | Recipes: project loop, findings, test failures, changing the pipeline |
| `CHANGELOG.md` | Release history of the pipeline and plugin |
| `diagrams/` | Pipeline diagram |
| `simulations/` | Teaching runs of the pipeline: report and gaps per run |
| `pipeline-plugin/` | Agent entry points in `claude/` and `codex/`, with shared procedures, scripts, templates, and repo scaffolds. Claude hooks are in `claude/hooks/hooks.json` |
| `task-manager/` | Project and work item templates for any task manager (Linear, Jira, ...) |

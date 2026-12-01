# ai-native-pipeline

A pipeline for building products with AI coding agents. A system design repo is the single source of truth, each code repo has its own agent session, and humans make the decisions at defined gates.

## What this pipeline is

Agents write code fast, but on their own they drift. They make up interfaces, work around gaps without telling anyone, and grade their own work. This pipeline prevents that by giving every agent the same context and limits:

- **One source of truth.** A system design repo (`prd.md`, `components.md`, `dataflow.md`, `userflow.md`, `constraints.md`) describes the whole product. Only the design session edits it.
- **One agent per subsystem.** Each code repo (frontend, backend, app, HW…) has its own session, and sessions run in parallel. Every code repo includes the design repo as a read-only submodule and imports its `CLAUDE.md`, so all agents share the same system model.
- **Spec before code.** Each agent turns the system design into a subsystem spec and a plan before it writes any code. An independent reviewer checks the plan against the system design.
- **Findings, not workarounds.** When an agent finds a gap or contradiction, it records it in a findings archive and pauses. A gap in the system design becomes an issue in the design repo with a suggested fix; the System designer decides by committing a design change or closing the issue, and each code repo takes the design update when its progress allows. Local gaps are decided in the repo. A reviewer checks the code matches the design before it merges.
- **Humans at the gates.** Product management sets the scope and owns `prd.md`. The System designer approves the system design and decides design findings. Developers choose the code repos and review the work. Agents do everything in between.
- **Same method everywhere.** The pipeline ships as a Claude Code plugin:
  - Skills fix the procedure for each step.
  - Templates fix the output format.
  - Hooks enforce the rules that must never break.

The full flow is in [diagrams/ai-native-development-pipeline.drawio](diagrams/ai-native-development-pipeline.drawio). The rules are in [PIPELINE.md](PIPELINE.md).

## Long-term use

| How often | What | Where |
|---|---|---|
| Once per machine | Install the plugin | Claude Code |
| Once per product | Create the design repo; create code repos after the first system design is approved | [Initialize repos](#initialize-repos) |
| Every project | Run the loop: change `prd.md`, run skills, decide at gates | Design and code repos ([COOKBOOK.md](COOKBOOK.md)) |
| Every few projects | Improve the pipeline | This repo |

**Day to day**, you work in the design and code repos, not here. The skills carry the procedure, and your job is the gates: design approval, findings, green light, diff review, merge.

**Improve the pipeline** by treating this repo as a product:

- Review findings, revise loops and test failures every few projects.
  - A recurring kind of finding means a design template is missing a field.
  - A recurring deviation means a spec template or a constraint is unclear.
- When an instruction is ignored more than once, move it into a hook.
- Add a skill or template only when a manual step keeps repeating.
- Release through PRs: bump `version` in `pipeline-plugin/.claude-plugin/plugin.json` and add an entry to [CHANGELOG.md](CHANGELOG.md). Projects update when they're ready, so a change never breaks a feature in progress.

**New contributors** read `PIPELINE.md` once and install the plugin. After that, the skills guide them.

## Initialize repos

### 1. Install the plugin (once per machine)

In Claude Code:

```
/plugin marketplace add Behn4m/ai-native-pipeline
/plugin install pipeline@done-ai-native
```

Type `/pipeline:` to check that the skills are listed.

### 2. Create the design repo (once per product)

You need the [GitHub CLI](https://cli.github.com/) signed in. A GitHub organization with a developers' team, on a plan that can protect a private repo's `main`, is recommended. The command checks this, applies what your account supports, and warns and continues for the rest:

- **Free plan, private repo:** `main` can't be protected, so nothing stops a direct push or an unapproved merge. Rerun after upgrading to protect it.
- **Personal account:** no teams and no read-only role, so developers are not added. Anyone you add can write, and their commits would count as design decisions.

1. Run `/pipeline:init-design` and answer its questions. It shows the plan, and after you confirm it:
   - creates `<product>-design` from the scaffold, with the product name and both GitHub handles filled in;
   - gives **write** access to the System designer and product management, and **triage** to the developers' team (organizations), which is enough to open, label and assign findings;
   - protects `main` where the plan allows it: pull requests only, with one approval when the two roles are held by two people;
   - reads the settings back and reports what passed, failed or is pending.
2. Product management fills in `prd.md`, which holds only a few titles, and tells the agent it is ready for review (or runs `/pipeline:prd`).
3. The agent reviews it, numbers the acceptance criteria and opens a PR. After approval, it merges the PR when you say so.

For the first project, the design docs are empty, so the whole PRD is its change. From then on, each project is a new update to `prd.md`, handed to the development teams. Write access is how the pipeline knows who holds the two roles; organization owners always have it too.

### 3. Create a code repo (once per subsystem)

Code repos follow the design. After the System designer approves the first project's system design (step 2), the developers decide which code repos its subsystems need and name them. Do the same whenever a later project adds a subsystem.

For each repo, a developer runs `/pipeline:init-code` and answers its questions. It checks that the design is approved, shows the plan, and after you confirm it:

- creates the repo from the scaffold, with the subsystem, its `CMP-` IDs (read from `components.md`) and your build and test commands filled in;
- adds the design repo as the `design/` submodule;
- creates the findings archive branch `pipeline/findings`;
- gives **write** to the developers' team (organizations);
- protects `main` and `pipeline/findings` where the plan allows it, and warns and continues where it doesn't;
- offers to post the repo on the design PR, so the System designer can fill the Repo column.

### 4. Set up Linear

Create the project and issues from [linear/](linear/).

Then run your first project with [COOKBOOK.md](COOKBOOK.md).

## Contents

| Path | Purpose |
|---|---|
| `PIPELINE.md` | Rulebook: roles, steps, gates, IDs |
| `COOKBOOK.md` | Recipes: project loop, findings, test failures, changing the pipeline |
| `CHANGELOG.md` | Release history of the pipeline and plugin |
| `diagrams/` | Pipeline diagram |
| `simulations/` | Teaching runs of the pipeline: report and gaps per run |
| `pipeline-plugin/` | Claude Code plugin: skills, templates, hooks, and the starter files for new design and code repos (`scaffolds/`) |
| `linear/` | Linear project and issue templates |

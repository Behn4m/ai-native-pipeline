# ai-native-pipeline

A pipeline for building products with AI coding agents. A system design repo is the single source of truth, each code repo has its own agent session, and humans make the decisions at defined gates.

## What this pipeline is

Agents write code fast, but on their own they drift. They make up interfaces, work around gaps without telling anyone, and grade their own work. This pipeline prevents that by giving every agent the same context and limits:

- **One source of truth.** A system design repo (`prd.md`, `components.md`, `dataflow.md`, `userflow.md`, `constraints.md`) describes the whole product. Only the design session edits it.
- **One agent per subsystem.** Each code repo (frontend, backend, app, HW…) has its own session, and sessions run in parallel. Every code repo includes the design repo as a read-only submodule and imports its `CLAUDE.md`, so all agents share the same system model.
- **Spec before code.** Each agent turns the system design into a subsystem spec and a plan before it writes any code. An independent reviewer checks the plan against the system design.
- **Findings, not workarounds.** When an agent finds a gap or contradiction, it records it in a findings archive and pauses. You decide. Decisions that affect other subsystems go into the system design straight away; the rest are proposed as design changes before the code merges, and a reviewer checks the code matches the updated design.
- **Humans at the gates.** You set the scope, approve deviations, review the diff and confirm merges. Agents do everything in between.
- **Same method everywhere.** The pipeline ships as a Claude Code plugin:
  - Skills fix the procedure for each step.
  - Templates fix the output format.
  - Hooks enforce the rules that must never break.

The full flow is in [diagrams/ai-native-development-pipeline.drawio](diagrams/ai-native-development-pipeline.drawio). The rules are in [PIPELINE.md](PIPELINE.md).

## Long-term use

| How often | What | Where |
|---|---|---|
| Once per machine | Install the plugin | Claude Code |
| Once per product | Create the design repo and code repos; baseline an existing product (Project 0) | [Initialize repos](#initialize-repos) |
| Every project | Run the loop: change `prd.md`, run skills, decide at gates | Design and code repos ([COOKBOOK.md](COOKBOOK.md)) |
| Every few projects | Improve the pipeline | This repo |

**Day to day**, you work in the design and code repos, not here. The skills carry the procedure, and your job is the gates: green light, findings, diff review, merge.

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

1. Create a repo, e.g. `<product>-design`.
2. Copy everything from `scaffolds/design-repo/` into it.
3. Fill the `<placeholders>` in `CLAUDE.md`.
4. Commit to `main`.
5. Give the system design its starting point:
   - **New product:** nothing more. The docs stay as templates, and your first project writes them.
   - **Existing product:** run Project 0, the baseline. Clone the code repos locally and run `/pipeline:baseline <code-repo-path> ...` in the design repo. It drafts all five docs from the code as it is today and opens a baseline design PR with the evidence, mismatches and open questions. Review it, answer the questions, decide each mismatch (first project or known issue), and merge it. It changes no code.

From then on, each project is a new update to `prd.md`, handed to the development teams.

### 3. Create a code repo (once per subsystem)

A code repo needs its subsystem's `CMP-` IDs on design main. For an existing product, create it after the baseline merges. For a new product, create it after your first project's step 2 names the components on its design branch; `/pipeline:spec` checks that branch out in the submodule.

1. Create a repo, e.g. `<product>-backend`.
2. Copy everything from `scaffolds/code-repo/` into it.
3. Add the design repo as a submodule:

   ```
   git submodule add <design-repo-url> design
   ```

4. In `CLAUDE.md`, fill:
   - The **Subsystem** section: subsystem, owned `CMP-` IDs, Linear project.
   - The **Build and test** commands.
5. Commit. The scaffold's `.gitignore` keeps the findings archive out of code branches.
6. After the first `/pipeline:finding` creates the `pipeline/findings` branch, protect it on GitHub: no deletion, no merging into `main`.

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
| `scaffolds/` | Starter files copied once into new design and code repos |
| `pipeline-plugin/` | Claude Code plugin: skills, templates, hooks |
| `linear/` | Linear project and issue templates |

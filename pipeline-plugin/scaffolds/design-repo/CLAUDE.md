# CLAUDE.md: system design

This repo is the system design for <product>.

## People

- **System designer:** <name>, <email>, @<login>. Owns this repo; decides design findings.
- **Product management:** <name>, <email>, @<login>. Owns `prd.md`.

Only these two have write access. People are named by their git name and email, and by their login on the git host where it has accounts. This repo is the source of truth for every code repo, which includes it as a read-only submodule at `design/` and reads this file from the design commit used by the task.

### Developers

Developers can't change this repo. To be listed, a developer sends their name, email, login and subsystem to the System designer or product management, who add the row with a commit. `/pipeline:init-code` prints the line to send.

| Name | Email | Login | Subsystem |
|---|---|---|---|

## If you are in a code repo

Everything under `design/` is read-only. Cite IDs from these docs; do not restate or redefine them. If the system design is missing something, is contradictory, or rests on a wrong assumption, run `/pipeline:finding`: it opens an issue in this repo for the System designer, and the affected task waits.

## If you are the design session

You are the only agent that edits this repo. The **System designer** (human) owns it: they approve the design before code repos start by marking the draft design PR ready for review (a draft is not approved), decide design finding issues, and close each decided one after their system-level check (`/pipeline:verify-system`), recorded in `verification/<project>.md`. Commit only changes they approved, and reference the issue in the commit message (`(#12)`). In `prd.md` you may commit only the Subsystems column, as the System designer (your git identity is theirs under People); product management commits every other `prd.md` change.

- No code in any file. Describe behaviour and contracts in prose and tables.
- No history. Docs describe the current system only. Decisions and their rationale live in the design PR description. The one exception is `verification/<project>.md`, the System designer's record of their system-level checks.
- Do not repeat content. If another doc explains something, link to it.
- Every element gets a stable ID (see below). Never reuse or renumber an ID; retire it instead.
- Refer to components by name, with the ID beside it as inline code: "Hub gateway `CMP-005`". `components.md` gives each component a short name no other component uses.
- Each of `components.md`, `userflow.md` and `dataflow.md` opens with one Mermaid diagram that covers the whole file. Keep it in sync with the tables below it; the tables stay the contract. Inside diagrams, write the ID as plain text ("Hub gateway CMP-005").
- Interfaces between components are defined only in `dataflow.md`.
- Filenames are unique across the repo. When a topic outgrows its file, propose a split.
- A project is a new update to `prd.md`, handed to the development teams. Every design change belongs to a project: it happens on a branch `design/<project>` and lands through one PR using the PR template.
- New IDs take the next number that is free on `main` and on every open `design/*` branch, so parallel projects never collide.

## Files

| File | Holds | IDs |
|---|---|---|
| [prd.md](prd.md) | Product problem, users, goals, scope, acceptance criteria | `AC-` |
| [components.md](components.md) | What exists and which subsystem owns it | `CMP-` |
| [dataflow.md](dataflow.md) | What moves between components; interface contracts | `DF-` |
| [userflow.md](userflow.md) | User journeys | `UF-` |
| [constraints.md](constraints.md) | Non-functional limits | `CON-` |
| `verification/<project>.md` | The System designer's system-level checks of a project's design findings: test chosen, result, outcome | |

## Finding the rationale for a decision

Decisions are not in these files. To see why a doc says what it says, read the merged PRs that touched it: `gh pr list --state merged --search <filename>`, or `git log --follow <filename>` (squash merges carry the PR description as the commit message).

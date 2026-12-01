---
description: Step 2 of the pipeline. Write or update the system design on a design branch, open the design PR as a draft and ask the System designer to approve it by marking it ready for review. Also commits the design changes the System designer approves for design finding issues. Run in the design repo.
argument-hint: <project-slug>
disable-model-invocation: true
---

Run in the **design repo**. Follow its CLAUDE.md strictly: no code, no history, link instead of repeating, stable IDs, interfaces only in dataflow.md.

Project: $ARGUMENTS

1. Create or switch to branch `design/$ARGUMENTS`.
2. Read this project's change to `prd.md`: `git fetch -q origin && git diff origin/main...HEAD -- prd.md`. If `prd.md` is unchanged, stop: every project starts with a `prd.md` change. Exception, the first project: if `components.md` on `origin/main` still holds the scaffold's `<name>` placeholder, the whole merged `prd.md` is this project's change; fill the `TBD` subsystems of its ACs. If the change's scope or acceptance criteria are missing or ambiguous, list the questions and stop.
3. Read this project's design finding issues: `gh issue list --label finding --label project:$ARGUMENTS --state open --json number,title,body`. Commit only the changes the System designer approves in this conversation, exactly as approved; if they cover a gap another way, write that instead. A change to `prd.md` is made only when product management asks for it. Every commit that decides a finding references its issue in the message (`design: <change> (#<number>)`); that commit is the decision. Never close an issue: the System designer closes duplicates and skips, and code repos close completed ones when they take the update. Comments decide nothing.
4. Update `components.md`, `dataflow.md`, `userflow.md`, `constraints.md` and, if product management asked, `prd.md`. Refer to components by name with the ID beside it as inline code, for example "Hub gateway `CMP-005`". Keep each file's diagram in sync: the containment diagram in `components.md`, and the sequence diagrams in `userflow.md` and `dataflow.md`. New elements get the next ID free on `origin/main` and on every open `origin/design/*` branch (check them with `git grep <prefix> origin/main $(git branch -r --list 'origin/design/*')`). Retired IDs stay listed as retired. A changed DF gets its version bumped.
5. Check: every CMP has an owning subsystem and a name no other component uses; every DF has producer, consumer, payload, errors and version; every AC is pass/fail and names its subsystems; every diagram matches its tables.
6. Commit and push the branch. Open the PR as a draft using the repo's PR template, or update it if it exists (an approved PR stays ready). The PR description is the decision record: fill every section, list the milestones from the Linear project, and list this project's finding issues (label `project:$ARGUMENTS`) under "Design findings".
7. Ask the System designer to review and approve the design. Offer a flow trace as a tool for that review: a table with every UF step, the data it shows or sends, and the DF that carries it, with gaps marked. The System designer decides whether to use it. They approve by marking the draft design PR **ready for review**; never mark it ready yourself. A draft design PR is not approved, and code repos do not start before it is ready.
8. If this design adds a subsystem, tell the human that the developers decide its code repo and name, and post their choice on the design PR so the Repo column in `components.md` is filled from it.
9. Report: the branch name, the changed IDs (the added or changed ACs are this project's ACs), and the affected subsystems (these decide which code repos run step 3).

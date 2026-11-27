---
description: Project 0 of the pipeline, once per existing product. Draft the system design of the product as it exists today from its code repos and open the baseline design PR. Run in the design repo.
argument-hint: <code-repo-path> [<code-repo-path> ...]
disable-model-invocation: true
---

Run in the **design repo**. Follow its CLAUDE.md strictly: no code, no history, link instead of repeating, stable IDs, interfaces only in dataflow.md.

Code repos (local clones, read-only): $ARGUMENTS

The baseline describes the product **as it is**, not as it should be. It changes no code. Every later project is a normal update to it.

1. Check that design main is still the scaffold: `prd.md`, `components.md`, `dataflow.md`, `userflow.md` and `constraints.md` hold only `<placeholders>`. If any holds real content, stop: the product already has a system design, and changes go through `/pipeline:design`.
2. Check that each path above is a git repo. If none was given, ask for the code repo paths and stop. Never edit, commit to, or run anything in a code repo; read its files only.
3. Create branch `design/baseline` from main.
4. Read each code repo: its README and CLAUDE.md, its structure, entry points, API routes, messages and schemas, configuration, and tests.
5. Fill the system design docs from what the code and its docs show. Numbering starts at 001.
   - `components.md`: one CMP per part that is built or deployed on its own, with its subsystem and repo.
   - `dataflow.md`: one DF per interface between components, as the code implements it today: producer, consumer, transport, payload, errors, version 1. If producer and consumer disagree, do not pick one; describe the producer's side and list the mismatch (step 7).
   - `userflow.md`: one UF per user journey the code serves (screens, routes, commands).
   - `constraints.md`: only limits the code, configuration or docs actually state (timeouts, sizes, rates, platforms).
   - `prd.md`: problem, users and goals only where the repos' docs state them. Acceptance criteria: one AC per existing behaviour that a test covers, pass/fail, naming its subsystems. These become every later project's regression ACs.
6. Never guess. Anything the repos do not show goes to "Open questions" in the PR, not into the docs.
7. Check: every CMP has an owning subsystem and repo; every DF has producer, consumer, payload, errors and version; every AC is pass/fail and names its subsystems.
8. Commit and push the branch. Open a draft PR using the repo's PR template:
   - **Linear project** and **Milestones:** "None (baseline)."
   - **PRD change:** "Project 0: baseline of the product as it exists."
   - **Decision:** what the system design now describes, in one paragraph.
   - **Changed IDs:** every ID, all `added`.
   - **Affected subsystems:** "None. The baseline changes no code; it merges after human review, without code PRs."
   - Add three sections after Changed IDs:
     - **Evidence:** each ID → the code repo files it was read from.
     - **Mismatches:** each interface where producer and consumer disagree, and each place the code contradicts its own docs.
     - **Open questions:** everything the code did not show.
9. Report: the branch name, the ID counts per doc, the mismatches and the open questions. Tell the human to:
   - Review the PR and answer the open questions. Apply the answers they give in this conversation on `design/baseline`, push, and update the PR.
   - Decide each mismatch: make it the first project, or record it as a known issue in Linear. The baseline keeps describing the code as it is.
   - Merge the PR, then set up each code repo against design main (pipeline README, "Create a code repo").

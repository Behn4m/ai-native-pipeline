# Gaps and solutions: HomeHub `home-mvp`

Pipeline gaps found in the [simulation](REPORT.md), with the decision taken in the gap review and what changed in the pipeline. Low-severity gaps are listed at the end and not yet reviewed.

## Decided and fixed

### G6 (high) + G4: the system design reached implementation unreviewed

- **Sample:** step 2's self-check passed (every component had an owner, every interface its fields), yet UF-003 shows a claim code no interface carries, and `GET /devices` returns a list no interface sends. Both surfaced at step 3 in two repos. Step 1 scope also passed by silence.
- **Effect:** each hole cost a finding cycle in every affected repo; the most important document of the project had no approval before code repos started.
- **Decision:** new human role **System designer**. They own the system design and approve it at the end of step 2, before any code repo starts. They may use AI tools (for example a flow trace: every user-flow step's data carried by a named interface). They approve by marking the draft design PR ready for review; a draft is not approved.
- **Changed:** PIPELINE.md roles and step 2 gate; `/pipeline:design` ends by asking for approval and offers the flow trace; `/pipeline:spec` stops while the design PR is a draft.

### G12 (high) + G7, G14, G17: design findings had no single home and no clear timing

- **Sample:** the claim-code gap was raised in both repos; the 3.7 s system-level result was filed in one repo arbitrarily; after the design changed, plans still cited finding text and the old design version.
- **Effect:** duplicates, findings tracked across another repo's archive, and repos building interfaces from finding text instead of `dataflow.md`.
- **Decision:** a finding that touches the system design becomes **an issue in the design repo right away**, with the problem, evidence and a suggested change, assigned to the System designer. The affected work waits. The System designer decides with a design-branch commit that references the issue (the suggestion or another way to cover the gap), or closes the issue as `duplicate` or `not planned`; comments decide nothing. Each design commit is a design update. Each code repo **takes the update when its progress allows**; a task blocked by the finding takes it first, and every repo is on the final design head before the merge gate. **Local** findings (one repo's internals) stay in the repo, are decided by product management and listed in the code PR.
- **Changed:** finding scopes are `local` / `design`; `/pipeline:finding` opens the issue; `/pipeline:findings-sync` reads issue state and runs the step 11 check; `/pipeline:spec` (step 12, "take design update") marks findings applied and closes their issues as completed with the SHA; a reopened issue reopens the finding; the design PR lists its project's finding issues; session-start hook wording.

### G2: code repos were set up before their components existed

- **Sample:** README setup asked for each code repo's "owned CMP IDs" while `components.md` was still a template; the repos had to be created after step 2.
- **Effect:** teams stall at setup or invent IDs; and which repos exist is a decision setup was hiding.
- **Decision:** after the System designer approves step 2, **developers** (human) decide which code repos the subsystems need and name them, using AI tools as they wish. Same rule when a later project adds a subsystem. Their choice is posted on the design PR so the design's Repo column matches.
- **Changed:** README setup order; PIPELINE.md roles (developers); COOKBOOK run table.

### G9: components were referred to by code

- **Sample:** "CMP-005 → CMP-003 claim code" forced the reader back to the components table.
- **Effect:** slower, error-prone review.
- **Decision:** name first, ID beside it as inline code: "Hub gateway `CMP-005` → Cloud link `CMP-003` (`DF-007`)". `components.md` owns short, unique names; the design check flags a name used twice.
- **Changed:** design repo CLAUDE.md writing rules, scaffold templates, `/pipeline:design` check.

### G10: flows were tables

- **Sample:** following one remote command meant reading DF-006, DF-004, DF-002 and DF-005 in four places.
- **Effect:** hard to review; the claim-code hole would have stood out in a diagram.
- **Decision:** `userflow.md` and `dataflow.md` each open with one Mermaid sequence diagram covering all their cases (user flows as labelled sections, failure paths as `alt`; interfaces as labelled arrows). Per-interface field and error tables stay as the contract.
- **Changed:** scaffold templates, design repo CLAUDE.md, `/pipeline:design` keeps diagrams in sync.

### G11: no picture of the structure

- **Sample:** which components belong to the hub had to be read row by row.
- **Effect:** slower design review and repo choice (G2).
- **Decision:** `components.md` opens with one containment diagram: each subsystem with its components inside, externals apart, no connections.
- **Changed:** components.md scaffold template, `/pipeline:design`.

### G13: a design question was filed as a plan deviation

- **Sample:** the cloud plan returned 504 on a missing ack, not defined in DF-006, and listed it as a deviation; only the step 5 reviewer caught it.
- **Effect:** a design change nearly passed as a local choice, unseen by the System designer.
- **Decision:** a deviation never needs a design change; anything that would is a finding.
- **Changed:** plan template (no "design change needed" column), plan skill, verify-plan check.

### G15: an acceptance criterion changed without product sign-off

- **Sample:** hub#F-002 moved the prd goal and AC-004 from 3 s to 4 s through the design path only.
- **Effect:** the System designer could change a product promise while fixing a design problem.
- **Decision:** a finding whose change touches `prd.md` (goal, scope, AC) is decided only when **product management** commits that part to the design branch, referencing the finding's issue, as well as the System designer's design commit.
- **Changed:** PIPELINE.md finding flow, finding skill.

### G19 (high, found in the review): roles were not bound to people

- **Sample:** after the fixes above, an approval was a comment starting `[system-designer] approved`, and the design skill posted it "in their name". Anyone, the agent included, could write it.
- **Effect:** every human gate on the design could be passed without the human.
- **Decision:** GitHub access decides the role. Only the System designer and product management have write access to the design repo (which holds `prd.md` and the system design); developers have triage access (open, label and assign issues). A design decision is a design-branch commit that references the finding's issue, or an issue closure by a design repo writer; comments decide nothing. Agents never commit a decision or close an issue on their own judgment. The design repo `CLAUDE.md` names both handles.
- **Changed:** README setup (access and protected main), PIPELINE.md roles and rules, design skill (no approval on someone's behalf), spec and findings-sync skills check the author's permission, design PR template.

## Not yet reviewed (low)

| Gap | Step | Gap | Suggested fix |
|---|---|---|---|
| G1 | 0 | The pipeline assumes GitHub and Linear | Describe PR and task-manager steps tool-neutrally |
| G3 | 0 | Skills can't be chained by one agent for a dry run | Document a dry-run mode for training |
| G5 | 2 | No convention for third-party devices or external API callers | Allow external components and actors |
| G8 | 3 | Spec skill doesn't say whether to record every finding or stop at the first | Record every finding found, then stop |
| G16 | 7 | No defined path from a step 9 design finding back to build | Decided step 9 findings return to step 7, then rerun 8 and 9 |
| G18 | 12 | CON-002 moved to 4 s but AC-005 kept 3 s | After a design update, check every AC against its constraints |

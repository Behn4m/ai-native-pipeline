# Verify system-level findings

Inputs: the project slug (`project`) and the absolute pipeline root supplied by the entry point. Ask for the project slug if it is missing. Validate the resulting branch with `git check-ref-format` before using it. Pass the completed refs and labels as single arguments.

Run in the **design repo**, on `design/<project>`. You never decide: the System designer chooses each test and each outcome, and only they close a decided finding issue.

1. `git fetch -q origin`. List the project's finding issues: `gh issue list --label finding --label project:<project> --state all --json number,title,state,stateReason,labels,body`. For each open issue, find its decision commits on the branch: `git log origin/design/<project> --grep '#<number>\b' --format='%h %an %s'`. An open issue with no such commit is not decided yet: list it as waiting for the System designer and skip it. Read earlier rows in `verification/<project>.md`, if it exists.
2. For each decided open issue, name the acceptance criteria it concerns, from the issue and its decision commits. If that isn't clear, ask the System designer.
3. Ask the System designer, for all issues in one message, how to check each one. Their choice is a decision and is recorded:
   - **Paper:** does the design now meet each AC, given its constraints (`CON-`), user flows and interfaces? A flow trace helps.
   - **Test reports:** the code repos' `.pipeline/test-report.md` on `work/<project>` (repos from the Repo column of `components.md`), the latest sim and real attempts, at a commit whose `docs/spec.md` `design_sha` includes the decision commits.
   - **End-to-end:** a system test across subsystems that the humans run; record what was run, where, and the result.
   - **Another check** they name.
4. Run the checks you can: the paper check, and reading test reports (`git clone -q --depth 1 -b work/<project> <repo> <scratch dir>`). Guide the humans through the rest. Show per issue and per AC: pass, fail or not shown, with the evidence.
5. Ask the System designer for each issue's outcome:
   - **Resolved:** the gap is closed.
   - **Deferred:** the gap stays, to be resolved in a named later project; with the reason.
   - **Known issue:** the gap is accepted; with the reason and its effect on users.
   - **Not resolved:** the issue stays open, and they decide it again with a design commit that references it (`design`).
6. Add one row per checked issue to `verification/<project>.md` (create it from `<pipeline-root>/templates/verification.md`). Never change earlier rows; a new check adds a new row. Commit it on `design/<project>` (`verify: <project> #3 resolved, #7 known issue`) and push, only if `git var GIT_AUTHOR_IDENT` is the System designer's name and email under People in `CLAUDE.md`; otherwise give them the file to commit.
7. Close the issues only after the System designer's explicit yes in this conversation, and only if `gh api user -q .login` is their login; otherwise give them these commands:
   - Resolved: `gh issue close <n> --reason completed --comment "Resolved, recorded in <record sha>"`
   - Deferred: `gh issue edit <n> --add-label deferred`, then `gh issue close <n> --reason "not planned" --comment "Deferred to <project>: <reason>. Recorded in <record sha>"`
   - Known issue: `gh issue edit <n> --add-label known-issue`, then `gh issue close <n> --reason "not planned" --comment "Known issue: <reason>. Recorded in <record sha>"`
   - Not resolved: leave it open.
8. Report a table (issue, ACs, test, result, outcome) and the issues still open. Next: each code repo runs `findings-sync` (step 11). The design PR merges only when every finding issue of the project is closed by the System designer.

---
description: Set up the code repo of one subsystem, after the System designer approved the design. The human creates the repo and sets access on GitHub; the agent pushes the scaffold, design submodule and findings archive, reads access back and asks the human to confirm it. Run by a developer, once per subsystem.
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh *)
---

The developers decide which code repos the subsystems need and what they are called. Never decide for them. You never create a repo or change access. You need only write access to the new repo.

1. Ask in one message for what you don't know yet: the link of the code repo, design repo (`<owner>/<repo>`), design branch (`design/<project>` while the project runs, `main` after it merged), subsystem, the developers' team slug (organizations only), local folder (default `./<repo name>`), and, if known, the Linear project link and the build, unit test, lint and simulation commands. The developer creates the repo on GitHub first, empty: no README, licence or .gitignore. Never guess a link. Unknown commands stay as placeholders.
2. Run the check, which changes nothing. Single-quote every value:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh" --repo <link> --design <owner/repo> --design-branch <branch> --subsystem <name> [--dev-team <team>] [--build <cmd>] [--unit <cmd>] [--lint <cmd>] [--sim <cmd>] [--linear <url>] --dir <path>`
   If it prints `STOP`, explain the reason and how to fix it, and stop.
3. Show every `WARN` first, prominently and in plain words, then the plan with the owned components. A warning never stops the setup. Ask for confirmation to push the scaffold.
4. After confirmation, run the same command with `--apply`. Report its `PASS`, `FAIL` and `WARN` lines. Then give the human the `ACCESS TO SET` list as printed, with its links and in its order, and ask them to say when it is done. Do not set any of it yourself.
5. When they say it is done, run the same command with `--verify` and show the `ACCESS CHECK` table as printed.
   - `MISMATCH`: say in plain words what differs and how to fix it. Repeat this step when they say it is fixed.
   - `MATCHES`: ask the human to confirm that this is the access they intend. A `WARN` row needs its own yes. Setup is done only after an explicit yes.
6. If the project's design PR is open, offer to post `[<subsystem>] code repo: <owner/name>` on it, and post it only after confirmation. The System designer fills the Repo column of `components.md` from it with a commit; the comment itself decides nothing.
7. Next: one Linear issue per milestone for this repo, then `/pipeline:spec <subsystem> design/<project>` in it.

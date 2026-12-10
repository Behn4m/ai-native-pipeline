---
description: Set up the code repo of one subsystem, after the System designer approved the design, on GitHub, GitLab or any other git host. The human creates the repo and sets access; the agent pushes the scaffold, design submodule and findings archive, reads access back where the host allows and asks the human to confirm it. Run by a developer, once per subsystem.
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh *)
---

The developers decide which code repos the subsystems need and what they are called. Never decide for them. You never create a repo or change access. You need only write access to the new repo.

1. Ask in one message for what you don't know yet: the link of the code repo (the developer creates it first, empty: no README, licence or .gitignore), the design repo's link, design branch (`design/<project>` while the project runs, `main` after it merged), subsystem, the developers' team (GitHub team slug, GitLab group path, or a name elsewhere), local folder (default `./<repo name>`), and, if known, the task manager project link and the build, unit test, lint and simulation commands. Never guess a link. Unknown commands stay as placeholders.
2. Run the check, which changes nothing. Single-quote every value:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh" --repo <link> --design <design repo link> --design-branch <branch> --subsystem <name> [--dev-team <team>] [--host <github|gitlab|other>] [--build <cmd>] [--unit <cmd>] [--lint <cmd>] [--sim <cmd>] [--task-project <url>] --dir <path>`
   If it prints `STOP`, explain the reason and how to fix it, and stop. If it warns that it can't check the design approval on this host, ask the developer to confirm the System designer approved it, and stop without a yes.
3. Show every `WARN` first, prominently and in plain words, then the plan with the owned components. A warning never stops the setup. Ask for confirmation to push the scaffold.
4. After confirmation, run the same command with `--apply`. Report its `PASS`, `FAIL` and `WARN` lines. Then give the human the `ACCESS TO SET` list as printed, with its links and in its order, and ask them to say when it is done. Do not set any of it yourself.
5. Give the developer the `SEND` line as printed: they send it to the System designer or product management, who add it to the Developers table in the design repo's `CLAUDE.md` with a commit. Developers never change the design repo.
6. When they say the access is set, run the same command with `--verify` and show the `ACCESS CHECK` table as printed.
   - `MISMATCH`: say in plain words what differs and how to fix it. Repeat this step when they say it is fixed.
   - `CONFIRM EACH ASK ROW`: the host can't be read. Ask about each `ASK` row by name and expected value, then about the rest.
   - `MATCHES`: ask the human to confirm that this is the access they intend.
   A `WARN` row needs its own yes. Setup is done only after an explicit yes.
7. If the project's design PR is open on GitHub, offer to post `[<subsystem>] code repo: <link>` on it, and post it only after confirmation. The System designer fills the Repo column of `components.md` from it with a commit; the comment itself decides nothing.
8. Next: one work item per milestone for this repo in the task manager, then `/pipeline:spec <subsystem> design/<project>` in it.

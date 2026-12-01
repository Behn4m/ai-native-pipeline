---
description: Create and configure the code repo of one subsystem on GitHub, after the System designer approved the design - repo, scaffold, design submodule, findings archive, access, protection. Run by a developer, once per subsystem.
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh *)
---

The developers decide which code repos the subsystems need and what they are called. Never decide for them.

1. Ask in one message for what you don't know yet: design repo (`<owner>/<repo>`), design branch (`design/<project>` while the project runs, `main` after it merged), subsystem, repo name, GitHub owner, private or public, the developers' team slug (organizations only), local folder (default `./<name>`), and, if known, the Linear project link and the build, unit test, lint and simulation commands. Unknown commands stay as placeholders.
2. Run the check, which changes nothing. Single-quote every value:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh" --design <owner/repo> --design-branch <branch> --subsystem <name> --name <repo> --owner <owner> --visibility <private|public> [--dev-team <team>] [--build <cmd>] [--unit <cmd>] [--lint <cmd>] [--sim <cmd>] [--linear <url>] --dir <path>`
   If it prints `STOP`, explain the reason and how to fix it, and stop.
3. Show every `WARN` first, prominently and in plain words, then the plan with the owned components. A warning never stops the setup. Ask for explicit confirmation: this creates a repo and gives people access.
4. After confirmation, run the same command with `--apply`. Report every `PASS`, `FAIL` and `WARN` line. On `FAIL`, say what to fix and rerun; it is safe to rerun.
5. If the project's design PR is open, offer to post `[<subsystem>] code repo: <owner/name>` on it, and post it only after confirmation. The System designer fills the Repo column of `components.md` from it with a commit; the comment itself decides nothing.
6. Next: one Linear issue per milestone for this repo, then `/pipeline:spec <subsystem> design/<project>` in it.

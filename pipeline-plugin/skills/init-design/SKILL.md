---
description: Set up the design repo of a new product, once per product. The human creates the repo and sets access on GitHub; the agent pushes the scaffold, reads access back and asks the human to confirm it. Then hand over prd.md to be filled.
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-design-repo.sh *)
---

You never create a repo or change access. You need only write access to the new repo.

1. Ask in one message for what you don't know yet: the link of the design repo, product slug, the GitHub logins of the System designer and product management, the developers' team slug (organizations only), and the local folder (default `./<repo name>`). The human creates the repo on GitHub first, empty: no README, licence or .gitignore. Never guess a link or a login.
2. Run the check, which changes nothing:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/init-design-repo.sh" --repo <link> --product <slug> --designer <login> --product-manager <login> [--dev-team <team>] --dir <path>`
   If it prints `STOP`, explain the reason and how to fix it, and stop.
3. Show every `WARN` first, prominently and in plain words, with what it means for this product, then the plan. A warning never stops the setup. Ask for confirmation to push the scaffold.
4. After confirmation, run the same command with `--apply`. Report its `PASS` and `FAIL` lines. Then give the human the `ACCESS TO SET` list as printed, with its links and in its order, and ask them to say when it is done. Do not set any of it yourself.
5. When they say it is done, run the same command with `--verify` and show the `ACCESS CHECK` table as printed.
   - `MISMATCH`: say in plain words what differs and how to fix it. Repeat this step when they say it is fixed.
   - `MATCHES`: ask the human to confirm that this is the access they intend, naming each person and team with their role. A `WARN` row needs its own yes. Setup is done only after an explicit yes.
6. Hand over the PRD. Give the path of `prd.md` and say: product management fills in the text under its five titles (Problem, Users, Goals, Scope, Acceptance criteria) in plain words, then runs `/pipeline:prd` or says it is ready for review, in a session in the design repo. Do not write the PRD's content.

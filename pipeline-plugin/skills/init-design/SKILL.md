---
description: Create and configure the design repo of a new product on GitHub, once per product - repo, scaffold, access, protected main - then hand over prd.md to be filled.
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-design-repo.sh *)
---

1. Ask in one message for what you don't know yet: product slug, GitHub owner (an organization, or their personal account), private or public, the GitHub logins of the System designer and product management, the developers' team slug (organizations only), and the local folder (default `./<product>-design`). Never guess a login.
2. Run the check, which changes nothing:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/init-design-repo.sh" --product <slug> --owner <owner> --visibility <private|public> --designer <login> --product-manager <login> [--dev-team <team>] --dir <path>`
   If it prints `STOP`, explain the reason and how to fix it, and stop.
3. Show every `WARN` first, prominently and in plain words, with what it means for this product, then the plan. A warning never stops the setup. Ask for explicit confirmation: this creates a repo and gives people access.
4. After confirmation, run the same command with `--apply`. Report every `PASS`, `FAIL`, `WARN` and `PENDING` line. On `FAIL`, say what to fix and rerun; it is safe to rerun.
5. Hand over the PRD. Give the path of `prd.md` and say: product management fills in the text under its five titles (Problem, Users, Goals, Scope, Acceptance criteria) in plain words, then runs `/pipeline:prd` or says it is ready for review, in a session in the design repo. Do not write the PRD's content.

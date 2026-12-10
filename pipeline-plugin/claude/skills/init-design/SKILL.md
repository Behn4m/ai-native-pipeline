---
description: Set up the design repo of a new product, once per product, on GitHub, GitLab or any other git host. The human creates the repo and sets access; the agent pushes the scaffold, reads access back where the host allows and asks the human to confirm it. Then hand over prd.md to be filled.
disable-model-invocation: true
allowed-tools: Read Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-design-repo.sh *)
arguments: []
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/init-design.md` using the values above.

---
description: Set up the code repo of one subsystem, after the System designer approved the design, on GitHub, GitLab or any other git host. The human creates the repo and sets access; the agent pushes the scaffold, design submodule and findings archive, reads access back where the host allows and asks the human to confirm it. Run by a developer, once per subsystem.
disable-model-invocation: true
allowed-tools: Read Bash(${CLAUDE_PLUGIN_ROOT}/scripts/init-code-repo.sh *)
arguments: []
---

Pipeline root: `${CLAUDE_PLUGIN_ROOT}`.

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/init-code.md` using the values above.

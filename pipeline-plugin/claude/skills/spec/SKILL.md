---
description: Derive or update a subsystem spec from an approved design branch. Run in a code repo.
argument-hint: <subsystem> <design-branch>
arguments: [subsystem, branch]
disable-model-invocation: true
allowed-tools: Read Bash(${CLAUDE_PLUGIN_ROOT}/scripts/design-state.sh *) Bash(git -C design *) Bash(git -C .pipeline/findings *) Bash(gh pr *) Bash(gh issue *)
---

- Subsystem (`subsystem`): $subsystem
- Design branch (`branch`): $branch
- Pipeline root: ${CLAUDE_PLUGIN_ROOT}

Read and follow `${CLAUDE_PLUGIN_ROOT}/procedures/spec.md` using the values above.

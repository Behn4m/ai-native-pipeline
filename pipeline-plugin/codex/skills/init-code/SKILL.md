---
name: pipeline-init-code
description: Set up the code repo of one subsystem, after the System designer approved the design, on GitHub, GitLab or any other git host. The human creates the repo and sets access; the agent pushes the scaffold, design submodule and findings archive, reads access back where the host allows and asks the human to confirm it. Run by a developer, once per subsystem.
---

<!-- inputs: -->

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/init-code.md` under the pipeline root.

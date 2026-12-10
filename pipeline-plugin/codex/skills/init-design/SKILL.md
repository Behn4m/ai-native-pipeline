---
name: pipeline-init-design
description: Set up the design repo of a new product, once per product, on GitHub, GitLab or any other git host. The human creates the repo and sets access; the agent pushes the scaffold, reads access back where the host allows and asks the human to confirm it. Then hand over prd.md to be filled.
---

<!-- inputs: -->

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/init-design.md` under the pipeline root.

---
name: pipeline-prd
description: Review a new product's first prd.md once the human says it is ready, open its PR, and merge it after approval. Run in the design repo. Use when the human says the first PRD is ready for review, or that its PR is approved.
---

<!-- inputs: -->

Resolve the real path of this skill directory, following its installation symlink. The pipeline root is three directories above the resolved directory. If this entry point was copied or the procedure cannot be found, ask for the absolute path to the `pipeline-plugin` directory.

Read and follow `procedures/prd.md` under the pipeline root.

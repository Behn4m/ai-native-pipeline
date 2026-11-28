---
result: pass / fail
plan: docs/plan.md
design_sha: <commit>
---

# Verify report

## Checks

| Check | Result | Notes |
|---|---|---|
| Every spec item maps to the plan | pass / fail | |
| Every cited ID exists in the system design | pass / fail | |
| No interface defined outside dataflow.md | pass / fail | |
| No deviation changes the system design | pass / fail | A design-changing deviation must be a design finding |
| Every AC in the spec has a test | pass / fail | |
| Plan respects every applicable CON | pass / fail | |
| Plan matches this project's `prd.md` change | pass / fail | |
| Regression ACs without an automated test | none / listed | Warning only: each is listed under Questions for green light |

## Deviations for approval

| Deviation | Reason | Impact |
|---|---|---|
| <deviation> | <reason> | <impact> |

## Questions for green light

- <product question>

---
status: draft
project: <project>
work_items: <links, one per milestone>
design_sha: <design submodule commit>
---

# Implementation plan: <repo>, project <project>

One plan per code repo per project. Each task names its milestone and work item.

`status` moves draft → verified (step 5) → approved (step 6, human only). Build starts only at approved.

## Approach

<Key choices in one paragraph.>

## Mapping

| Spec item | Module / file | Task |
|---|---|---|
| UF / DF / CON ID | <where> | T1 |

## Test mapping

| AC ID | Project / regression | Test type | Location |
|---|---|---|---|
| AC-xxx | project | unit / sim / real | <path or procedure> |
| AC-xxx | regression | automated | <path> |

## Dependencies

- <other subsystem's DF ID that must be live, new libraries>

## Deviations

Places this plan narrows the spec without changing the system design. Each one needs approval at green light. Anything that would change the system design is not a deviation: raise a design finding instead.

| What | Why |
|---|---|
| <deviation> | <reason> |

## Open points

- **Design questions** (become findings): <question>
- **Product questions** (for green light): <question>

## Risks

- <risk, what would reveal it>

## Tasks

| Task | What | Milestone | Work item |
|---|---|---|---|
| T1 | <small step that builds and tests on its own> | M1 | <link> |

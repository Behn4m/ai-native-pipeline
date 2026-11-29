---
id: F-xxx
project: <project>
raised_at: step <n>
type: gap / contradiction / wrong assumption
scope: local / design
status: open
synced_to: <design repo issue URL / known issue in code PR>
---

# F-xxx: <title>

## Refers to

<IDs and files involved.>

## Scope reason

<Why local or design. Design if covering the gap changes a system design doc (DF, CON, CMP, UF or AC). Local if only this repo's internals change.>

## Evidence

<What was found, where, how to reproduce.>

## Impact

<What is blocked or would be wrong if ignored.>

## Options

| Option | Consequence |
|---|---|
| <option> | <consequence> |

## Recommendation

<Agent's recommendation, one line.>

## Suggestion

<Design findings: the exact design change that would cover the gap (file, section, new text). Say if it changes prd.md, which also needs product management. Local findings: "none".>

## Decision

<Local: product management's choice. Design: from the issue: the design-branch commit that references it (SHA, author, what the design now says) and product management's commit if prd.md changes; or the System designer's closure as duplicate (of #n) or not planned, with the reason. Then set status: decided.>

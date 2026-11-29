# Simulation report: HomeHub `home-mvp`

A teaching run of the pipeline from scratch, through all 17 steps, before the gap fixes in [GAPS.md](GAPS.md). The product is an Android Matter hub and a cloud backend. Agents played every session by following the skill files; a human made every gate decision. Code was stubbed and assumed to work, so the run tests the process, not the product.

## Setup

| Item | In the run |
|---|---|
| Repos | `home-design` (system design), `home-hub` (subsystem hub), `home-cloud` (subsystem cloud) |
| GitHub | Local bare repos stood in for remotes; PRs were markdown files |
| Linear | A markdown file stood in for the task manager |
| Devices | Third-party Matter Wi-Fi plugs and lights (external, no repo) |

## Scope

`prd.md` for HomeHub: one hub controls Matter Wi-Fi on/off devices at home (also with the internet down) and remotely through a cloud REST API. Out of scope: Thread/BLE devices, a phone app, automations, voice, more than one home.

| AC | Criterion | Subsystems |
|---|---|---|
| AC-001 | Hub commissions a Matter Wi-Fi device from its setup code | hub |
| AC-002 | Internet down: local command changes the device within 1 s | hub |
| AC-003 | Signed-in user registers a hub; cloud shows it online | hub, cloud |
| AC-004 | Remote command changes the device within 3 s (**4 s after hub#F-002**) | hub, cloud |
| AC-005 | Device state change shows in the cloud within 3 s | hub, cloud |
| AC-006 | Command to an offline hub returns "hub offline" within 5 s | cloud |

## Timeline

Each box is one event in time order; colour shows who acted. Letters mark reruns and decisions between numbered steps.

```mermaid
flowchart LR
  classDef human fill:#e8f1e4,stroke:#4e8a3e,color:#22251f
  classDef design fill:#e7edf7,stroke:#3e63a8,color:#22251f
  classDef impl fill:#faeee2,stroke:#c0732e,color:#22251f
  classDef review fill:#f0e9f6,stroke:#7b4fa0,color:#22251f
  classDef bad fill:#f7e3e1,stroke:#b3372c,color:#22251f

  S0[0 Setup]:::design --> S1[1 Scope]:::human --> S2[2 System design]:::design --> SR[Code repos]:::impl
  SR --> S3["3 Spec<br/>3 findings"]:::bad --> S3a[3a Decide]:::human --> S3b["3b Sync reverted<br/>rule G12"]:::bad --> S3c[3c Spec rerun]:::impl
  S3c --> S4[4 Plan]:::impl --> S5["5 Verify plan<br/>fail"]:::bad --> S5a["5a Decide F-003"]:::human --> S5b[5b Verify rerun]:::review
  S5b --> S6[6 Green light]:::human --> S7[7 Build]:::impl --> S8[8 Sim test]:::impl --> S9["9 Real test<br/>3.7 s vs 3 s"]:::bad
  S9 --> S10[10 Review diff]:::human --> S11[11 Findings sync]:::impl --> S12[12 Apply design]:::human --> S3d[3d Spec rerun]:::impl
  S3d --> S13[13 Conformance]:::review --> S14[14 Code PRs]:::impl --> S15[15 Confirm merge]:::human --> S16[16 Merge design]:::human --> S17[17 Merge code]:::impl
```

## Steps

| # | Step | Who | Result |
|---|---|---|---|
| 0 | Setup | Claude | Design repo from scaffold |
| 1 | Project scope | Human | `prd.md` with AC-001..006, milestones M1 local, M2 remote. Approved by silence (gap G4) |
| 2 | System design | Design session | 7 components, 6 interfaces, 4 user flows, 5 constraints; draft design PR. Self-check passed |
| — | Code repos | Claude | Created after step 2, because their component IDs only exist then (G2) |
| 3 | Subsystem spec | Implementation | Stopped on 3 findings in two repos |
| 3a | Decide findings | Human | Claim code issued by the cloud; device list sent by the hub |
| 3b | Findings sync | Implementation | Posted, then reverted: human rule G12 holds design changes until implementation is done |
| 3c | Spec rerun | Implementation | Specs rely on decided findings |
| 4 | Implementation plan | Implementation | Plans in both repos; cloud files a design gap as a deviation (G13) |
| 5 | Verify plan | Reviewer | **Fail**: two interfaces exist only in findings |
| 5a | Decide | Human | Rule G12 adopted as the model; cloud#F-003 decided (504 timeout) |
| 5b | Verify rerun | Reviewer | Pass in both |
| 6 | Green light | Human | Both plans approved |
| 7 | Build | Implementation | Stubs, one commit per task, T1–T5 per repo |
| 8 | Verify on simulation | Implementation | All project ACs pass |
| 9 | Verify on real scenario | Human + implementation | AC-004 measured 3.7 s; design failure → hub#F-002, decided 4 s; retest passes |
| 10 | Review diff | Human | Go |
| 11 | Findings sync | Implementation | 5 findings reported to the design PR as one review |
| 12 | Apply design suggestions | Human | All 4 changes applied (design @ `6eb2531`) |
| 3d | Spec rerun | Implementation | Specs cite the new interfaces; findings `applied` |
| 13 | Conformance check | Reviewer | Pass in both |
| 14 | Open code PRs | Implementation | Two code PRs; design PR boxes ticked |
| 15 | Confirm merge | Human | Confirmed |
| 16 | Merge design PR | Human | Design main @ `8ac65f2` |
| 17 | Merge code | Implementation | Submodules on design main; both code PRs squash-merged |

## Findings

All five touched the system design.

| Finding | Raised | Problem | Decision | Design change |
|---|---|---|---|---|
| home-hub#F-001 | step 3 | No interface creates the claim code the hub shows | Cloud issues a one-time code over the hub socket | New DF-007 claim code; UF-003 step 1 |
| home-cloud#F-001 | step 3 | Cloud never learns which devices a hub has | Hub sends its full list on connect and on change | New DF-008 device list |
| home-cloud#F-002 | step 3 | Same as home-hub#F-001, found separately | Follows home-hub#F-001 | none of its own |
| home-cloud#F-003 | step 5 | API has no answer when the device never acks | 504 "device timeout" | DF-006 version 2 |
| home-hub#F-002 | step 9 | 3 s remote is not achievable (3.7 s measured) | Relax to 4 s | prd goal, AC-004, CON-002 |

## Results

| Measure | Value |
|---|---|
| Steps completed | 17 of 17 |
| Findings | 5 (1 duplicate); 3 at step 3, 1 at step 5, 1 at step 9 |
| Human decisions | 11 |
| Failed checks | 3 (spec stop, verify plan, first real test) |
| Design at merge | 7 components, 8 interfaces (DF-007, DF-008 added; DF-006 v2), 4 user flows, 5 constraints |
| Product promise | Remote control 3 s → 4 s |
| Pipeline gaps | 18 (2 high, 10 medium, 6 low), see [GAPS.md](GAPS.md) |

## Lessons

- **The design is never complete.** A careful design still had two holes that showed only when each repo tried to build its part. Some holes can be caught on paper; others (the 3.7 s plug) only reality shows. Findings are the pipeline working.
- **Gates need an owner and a record.** Scope passed by silence, the system design had no approval before implementation, and an acceptance criterion changed without product sign-off.
- **One place for design questions.** Findings were spread over two repos' archives, one was a duplicate, and a system-level test result had no natural home. After the fixes, every design finding is an issue in the design repo.

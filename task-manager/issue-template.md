# Work item template

A work item is the task manager's unit of work: a Linear issue, a Jira story or task, a GitHub Projects item, or the like. Create one work item per code repo per milestone. The code repo has one plan for the whole project; each plan task names its milestone and work item.

- **Title:** [<subsystem>] <what this delivers>
- **Project / milestone:** <project> / <M>
- **Repo:** <code repo>
- **Design branch:** design/<project>
- **Acceptance criteria:** <AC IDs this issue must pass>
- **Owned components:** <CMP IDs>
- **Status flow:** Spec → Plan → Verify → Green light → Build → Sim → Real → Review → Findings check → Design update → Conformance → PR → Merged

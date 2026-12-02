# User flows

How users move through the system. Each step names the components involved, by name with the ID beside it.

## All flows

One sequence diagram for every user flow in this file: each flow is a labelled section, failure paths are `alt` blocks.

```mermaid
sequenceDiagram
  actor U as User
  participant A as Component name CMP-001
  Note over U,A: UF-001 Name
  U->>A: Action
  A-->>U: Response
  alt Failure condition
    A-->>U: What the user sees
  end
```

## UF-001: <name>

- **Actor:** <user>
- **Trigger:** <what starts it>
- **Outcome:** <what the user has at the end>

| Step | User does | System does | Components |
|---|---|---|---|
| 1 | <action> | <response> | <CMP IDs, DF IDs> |

Failure paths:

| When | User sees |
|---|---|
| <condition> | <behaviour> |

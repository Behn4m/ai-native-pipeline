# Components

Every part of the system, with the subsystem that owns it. Interfaces between components are in [dataflow.md](dataflow.md). The Repo column is filled from the developers' choice of code repos, posted on the design PR.

## Structure

One box per subsystem with its components inside; external parts in their own box. No connections: those are in [dataflow.md](dataflow.md).

```mermaid
flowchart TB
  subgraph sub1 ["Subsystem"]
    c1["Component name CMP-001"]
  end
  subgraph ext ["external"]
    c2["Third-party part CMP-002"]
  end
```

| ID | Component | Responsibility | Subsystem | Repo |
|---|---|---|---|---|
| CMP-001 | <name> | <one line> | <frontend / backend / app / hw / ...> | <repo> |

## <Component name> `CMP-001`

- **Responsibility:** <what it does and what it does not do>
- **Inputs / outputs:** <DF IDs>
- **Runs on:** <device, server, cloud>
- **Constraints:** <CON IDs>

# Dataflow

What moves between components. This is the only place interfaces are defined. Specs and plans cite `DF-` IDs and never redefine them.

## Overview

Every interface as a labelled arrow between components, by name with the ID beside it. The sections below are the contract for each one.

```mermaid
sequenceDiagram
  participant A as Component name CMP-001
  participant B as Component name CMP-002
  A->>B: What moves (DF-001)
  B-->>A: Reply or report (DF-002)
```

## DF-001: <Producer name> `CMP-xxx` → <Consumer name> `CMP-xxx`

- **Version:** 1
- **Transport:** <BLE / HTTP / MQTT / function call / ...>
- **Trigger:** <what causes it to be sent>
- **Direction and timing:** <one-way / request-response, rate, latency budget (CON ID)>

Payload:

| Field | Type | Unit | Required | Notes |
|---|---|---|---|---|
| <field> | <type> | <unit> | yes / no | <range, encoding, byte order> |

Errors and edge cases:

| Case | Behaviour |
|---|---|
| <timeout / missing field / retry> | <what each side does> |

Schema file: <path to OpenAPI / protobuf / JSON Schema, if any>

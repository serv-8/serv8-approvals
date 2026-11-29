# Serv8:Approvals - Detailed Design Document

## 1. Scope & Context

**Owned by the queue:** the parked-gate UX (queue, summary, ledger, decision),
the client contract layer (`lib/models.dart`), and the BFF call surface
(`lib/approvals_client.dart`).

**Explicitly NOT owned:**

| Concern | Owner |
|---|---|
| Gate evaluation, parking, ledger persistence | `serv8-agent` |
| Applying the approved action | the original caller, on retry |
| Token custody, proxy | Sentin8:BFF |

## 2. Runtime Architecture

```mermaid
graph TD
    RC["fetchRuntimeContext"] --> AUTH["BffAuthProvider.init"] --> CTX["ApprovalsContext"]
    CTX --> SHELL["ApprovalsShell"] --> QUEUE["QueuePage"]
    QUEUE --> CLIENT["ApprovalsClient"] --> TRANS["BffTransport"]
    TRANS -->|"/proxy/agent/v1/gate/..."| BFF["Sentin8:BFF"] --> AGT["serv8-agent"]
```

## 3. Data Model

The queue owns no tables. It reads the gate ledger and posts decisions; the
ledger, not the app, is the source of truth for what was decided.

## 4. API Surface

| Method | Proxy path | Purpose |
|---|---|---|
| GET | `/proxy/agent/v1/gate/parked` | the queue |
| GET | `/proxy/agent/v1/gate/parked/summary` | counts |
| GET | `/proxy/agent/v1/gate/decisions` | the ledger |
| POST | `/proxy/agent/v1/gate/decisions/{id}/claim` | take a gate |
| POST | `/proxy/agent/v1/gate/decisions/{id}/decide` | approve/refuse |
| POST | `/proxy/agent/v1/gate/decisions/{id}/delegate` | hand over, with expiry |
| POST | `/proxy/agent/v1/gate/decisions/{id}/suspend` | stop without deciding |

## 5. Cross-Cutting Concerns

- **Authentication.** Cookie-only on the browser; CSRF rides mutations.
- **Platform seam.** Sign-in redirect via `web_redirect.dart` (conditional
  import) so widget tests run on the VM.
- **Errors.** `ApprovalsApiException` renders a 403 as the owner-only rule.

## 6. Failure Modes & Recovery

| Failure | Behaviour |
|---|---|
| Unknown instance host | Fail-closed scaffold |
| A gate is claimed by someone else | The claim is refused; the queue refreshes |
| A decision on a suspended gate | Refused; the ledger shows the suspension |
| Delegation expires | The gate returns to the candidate group |

## 7. Concurrency & Performance Model

The queue, summary and ledger load in parallel. A decision refreshes all three,
so a decided gate leaves the queue and enters the ledger in the same render.

## 8. Invariants

1. The queue never executes the parked action.
2. The proposing agent can never decide its own gate.
3. A refusal carries a reason.
4. A delegation carries an expiry.
5. Bootstrap fails closed.

## 9. Testing Strategy

- **Widget:** fail-closed scaffold.
- **Client:** the parked queue decodes with its audience; decide is one POST;
  delegate carries an expiry; a `403` surfaces the owner-only rule; the summary
  decodes its three counts.

## 10. Open Questions

- **Decision SLA alerts.** The ledger tracks a due instant; a push/email on an
  approaching deadline would ride Sentin8:Push, which is out of this app's scope
  for now.
- **Evidence attachment.** An approver often wants a link to the run record; the
  `correlation_id` lookup exists in the agent API and could be surfaced here.

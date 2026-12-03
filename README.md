# Serv8:Approvals - Human Decision Queue App

**Website: [serv.sentin8.dev](https://serv.sentin8.dev/)** - the product pages, the design of record per service, and the security model.

## Summary

Serv8:Approvals is the human-decision surface for the serv8 gate ledger: every
agent action parked by a gate, why it parked (confidence, spend or risk class),
who may claim it and when it is due, and the recorded approve/refuse/delegate
decision. It talks to exactly one service - `serv8-agent` - and requests the
narrowest scope set of any serv8 app.

## Motivation

The vertical's whole safety argument rests on a human deciding the risky step.
If that decision is buried in the same app that proposes the action, the
proposer's context bleeds into the approver's judgment, and the accountability
the ledger records is weakened. A separate queue keeps the decision with the
person who owns the process, and makes "who decided, and on what evidence" the
one thing the surface is about.

## Architecture & High-Level Design

```mermaid
graph TD
    subgraph app["Serv8:Approvals (Flutter web)"]
        SHELL["ApprovalsShell"]
        QUEUE["QueuePage<br/>parked · summary · ledger"]
        CLIENT["ApprovalsClient"]
    end
    BFF["Sentin8:BFF"]
    AGT["serv8-agent<br/>(gate ledger)"]
    SHELL --> QUEUE --> CLIENT --> BFF --> AGT
```

## Key Traits and Data Structures

- `ApprovalsClient` - `summary`, `listParked`, `listDecisions`, `claim`,
  `decide`, `delegate`, `suspend`. The one service is `agent`.
- Models: `ParkedGate` (with `claimed` and `audience`), `ParkedSummary`,
  `GateDecision`.
- `ApprovalsContext` / `ApprovalsScope` - runtime, auth, typed client.

## Rationale, Trade-offs, and Alternatives

**Why a separate app and not a desk tab.** The decision is the whole job here,
and the queue is short. A tab in the desk would make the approver's screen also
a proposer's screen, which is exactly the separation the ledger exists to keep.

**Why the queue never executes the action.** Approving lets the original caller
retry; the queue records the decision only. That keeps one writer per record and
means an approval cannot itself become the write that failed a gate.

**Why a claim model.** An on-call CAB is a group, not a person. A gate is
offered to a candidate group and claimed by one approver, so two approvers do
not race and the ledger records who actually decided.

**Why a refusal requires a note.** "No" without a reason is a decision nobody
downstream can act on.

## Security & Compliance

- The narrowest scope set: `serv8:agent:gate:read` and `serv8:agent:gate:decide`.
- An agent can never decide its own gate; the decision records the human.
- Delegation carries an expiry so a handover does not become a permanent hole.
- No token held client-side; bootstrap fails closed.

## Run it

```bash
make start   # backend deps up, then the Flutter web dev server on :3200
make test    # widget + client tests
make build   # the web bundle
```

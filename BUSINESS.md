# Serv8:Approvals - Business Requirements & Functionality

> Audience: process owners, CAB members, and governance reviewers.

## 1. Business Purpose

- Put every parked agent action, and why it parked, in front of the human
  accountable for the process it would touch.
- Keep the decision the process owner's, with the proposer unable to decide it,
  so the ledger records a genuine separation of duties.
- Keep the queue short and the decision obvious, so an approval SLA can be met.

## 2. Scope

**In scope:** the parked-gate queue with summary counts and the recent decision
ledger; claim, decide (approve/refuse with a note), delegate (with expiry),
suspend.

**Out of scope:** executing the parked action (the original caller retries);
any definition, ticket or operations surface.

## 3. Users and What They Need

| Role | Need | Queue capability |
|---|---|---|
| Process owner | Decide the gates on their agents | Claim, approve, refuse with a note |
| CAB member | Decide normal/emergency changes | The same, on change-related gates |
| Security approver | Decide a proposed containment | The same, on `security` risk class |
| Delegated approver | Decide a handed-over gate | Delegate with an expiry |

## 4. Functional Requirements

| ID | Requirement |
|---|---|
| BR-APPR-01 | The queue lists every parked gate with its action, agent, risk class, record and park reason. |
| BR-APPR-02 | The summary shows parked, claimed and overdue counts. |
| BR-APPR-03 | A gate is offered to a candidate group and claimed by one approver. |
| BR-APPR-04 | Approving lets the original caller retry; the queue never executes the action. |
| BR-APPR-05 | Refusing requires a note. |
| BR-APPR-06 | Delegation carries an expiry. |
| BR-APPR-07 | A refused decision names the owner-only rule. |

## 5. Non-Functional Requirements

| ID | Requirement |
|---|---|
| NFR-APPR-01 | Bootstrap fails closed on an unknown host. |
| NFR-APPR-02 | No client-held token. |
| NFR-APPR-03 | The app talks to exactly one service and requests only the two gate scopes. |
| NFR-APPR-04 | Widget and client tests cover the fail-closed path and the decision contract. |

## 6. Traceability

| Requirement | FitSM process / serv8 service |
|---|---|
| BR-APPR-01..06 | Governance (BR-GOV-03/05) / `serv8-agent` gate ledger |
| BR-APPR-07 | Cross-cutting (Shield, owner-only rule) |

## 7. Success Criteria

| KPI | Target |
|---|---|
| Agent decisions that a human decided | 100 percent of gated writes |
| Gates decided by the proposing agent | zero |
| Refusals carrying a reason | 100 percent |

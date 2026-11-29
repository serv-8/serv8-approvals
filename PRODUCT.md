# Serv8:Approvals - the human decision queue

Where an agent's risky action waits for the person accountable for it.

## What it demonstrates

- **Every parked gate, and why it parked.** Confidence, spend or risk class:
  the reason is shown, not hidden. An approver who cannot see why an action
  parked cannot decide whether to let it run.
- **A claim model, not an assignment.** A gate is offered to a candidate group;
  one approver claims it. That is how an on-call CAB actually works.
- **The decision is the process owner's.** Approving lets the original caller
  retry the action; the queue never applies the action itself, which keeps one
  writer per record. The proposing agent can never decide its own gate.
- **A refusal says why.** The Refuse dialog requires a note, because "no"
  without a reason is a decision nobody downstream can act on.

## Who it serves

| Role | What they do |
|---|---|
| Process owner | Decide the gates on the process's agents |
| CAB member | Approve or refuse normal and emergency changes |
| Security approver | Decide a proposed containment |
| Delegated approver | Decide a gate handed over with an expiry |

## What it never does

- It never executes the parked action; it records the decision and lets the
  caller retry.
- It never lets the proposing agent decide its own gate.
- It talks to exactly one service (`agent`) and holds no token.

## Full documentation

- `DESIGN.md` - the architecture and the gate contract
- `BUSINESS.md` - the requirements and the gate traceability
- `SECURITY.md` - the platform security model this app inherits

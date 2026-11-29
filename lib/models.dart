// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Wire models for Serv8:Approvals.
///
/// The approval queue is the human-decision surface for the gate ledger: the
/// actions agents parked, why they parked, who may claim them and when they are
/// due. A gate decision is the one write, and it is the process owner's act -
/// never the proposing agent's (`serv8-agent` DESIGN §4).
library;

int? _int(dynamic v) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);
bool _bool(dynamic v) => v == true;
String _str(dynamic v) => v == null ? '' : v.toString();

/// One parked gate awaiting a decision.
class ParkedGate {
  final String id;
  final String action;
  final String agentName;
  final String riskClass;
  final String recordRef;
  final String? reason;
  final String? candidateGroup;
  final String? claimedBy;
  final String? delegatedTo;
  final DateTime? at;
  final DateTime? dueAt;
  final int? minutesToDue;
  final bool overdue;

  const ParkedGate({
    required this.id,
    required this.action,
    required this.agentName,
    required this.riskClass,
    required this.recordRef,
    required this.reason,
    required this.candidateGroup,
    required this.claimedBy,
    required this.delegatedTo,
    required this.at,
    required this.dueAt,
    required this.minutesToDue,
    required this.overdue,
  });

  factory ParkedGate.fromJson(Map<String, dynamic> j) => ParkedGate(
        id: _str(j['id']),
        action: _str(j['action']),
        agentName: _str(j['agent_name']),
        riskClass: _str(j['risk_class']),
        recordRef: _str(j['record_ref']),
        reason: j['reason'] as String?,
        candidateGroup: j['candidate_group'] as String?,
        claimedBy: j['claimed_by'] as String?,
        delegatedTo: j['delegated_to'] as String?,
        at: DateTime.tryParse(_str(j['at'])),
        dueAt: DateTime.tryParse(_str(j['due_at'])),
        minutesToDue: _int(j['minutes_to_due']),
        overdue: _bool(j['overdue']),
      );

  bool get claimed => claimedBy != null && claimedBy!.isNotEmpty;

  /// The claim a gate is offered under: a candidate group, not a person, so an
  /// on-call CAB works as an on-call CAB (`OSS research item 9`).
  String get audience =>
      candidateGroup ?? delegatedTo ?? (claimedBy ?? 'unassigned');
}

/// The counts the queue header shows.
class ParkedSummary {
  final int parked;
  final int claimed;
  final int overdue;

  const ParkedSummary({
    required this.parked,
    required this.claimed,
    required this.overdue,
  });

  factory ParkedSummary.fromJson(Map<String, dynamic> j) => ParkedSummary(
        parked: _int(j['parked']) ?? 0,
        claimed: _int(j['claimed']) ?? 0,
        overdue: _int(j['overdue']) ?? 0,
      );
}

/// One gate decision row from the ledger.
class GateDecision {
  final String id;
  final String action;
  final String agentName;
  final String riskClass;
  final String result;
  final String? reason;
  final String? recordRef;
  final DateTime? at;

  const GateDecision({
    required this.id,
    required this.action,
    required this.agentName,
    required this.riskClass,
    required this.result,
    required this.reason,
    required this.recordRef,
    required this.at,
  });

  factory GateDecision.fromJson(Map<String, dynamic> j) => GateDecision(
        id: _str(j['id']),
        action: _str(j['action']),
        agentName: _str(j['agent_name']),
        riskClass: _str(j['risk_class']),
        result: _str(j['result']),
        reason: j['reason'] as String?,
        recordRef: j['record_ref'] as String?,
        at: DateTime.tryParse(_str(j['at'])),
      );
}

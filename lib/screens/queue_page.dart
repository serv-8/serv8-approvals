// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The gate decision queue.
///
/// Every parked gate is an agent's action waiting for a human. The queue shows
/// why it parked (confidence, spend, risk class), what it would touch, and when
/// it is due. Deciding is one call and the ledger records it; the app never
/// applies the action itself - approving a gate lets the original caller retry,
/// which keeps one writer per record (`serv8/DESIGN.md` §8 invariant 3).
library;

import 'package:flutter/material.dart';

import '../app_context.dart';
import '../approvals_client.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/states.dart';

class QueuePage extends StatefulWidget {
  const QueuePage({super.key});

  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends State<QueuePage> {
  late Future<List<ParkedGate>> _parked;
  late Future<ParkedSummary> _summary;
  late Future<List<GateDecision>> _ledger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  void _reload() {
    final client = ApprovalsScope.of(context).client!;
    _parked = client.listParked();
    _summary = client.summary();
    _ledger = client.listDecisions(limit: 50);
  }

  Future<void> _decide(ParkedGate g, bool approved) async {
    // A rejection always carries a note: "no" without a reason is a decision
    // nobody downstream can act on, so the dialog requires it.
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _DecisionDialog(approved: approved, gate: g),
    );
    if (note == null || !mounted) return;
    final client = ApprovalsScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await client.decide(g.id, approved: approved, note: note);
      messenger.showSnackBar(
        SnackBar(
          content: Text(approved ? 'Gate approved.' : 'Gate refused.'),
        ),
      );
      setState(_reload);
    } on ApprovalsApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Decision refused: ${e.operatorMessage}')),
      );
    }
  }

  Future<void> _claim(ParkedGate g) async {
    final client = ApprovalsScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await client.claim(g.id, candidateGroup: g.candidateGroup);
      messenger.showSnackBar(
        const SnackBar(content: Text('Gate claimed.')),
      );
      setState(_reload);
    } on ApprovalsApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Claim refused: ${e.operatorMessage}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Approvals',
          subtitle: 'Agent actions that parked for a human. The process owner '
              'decides; the proposing agent never can.',
          action: IconButton(
            onPressed: () => setState(_reload),
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
          ),
        ),
        AsyncView<ParkedSummary>(
          future: _summary,
          onRetry: () => setState(_reload),
          loadingLabel: 'Reading the queue',
          builder: (context, s) => Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Parked',
                  value: '${s.parked}',
                  caption: 'awaiting a decision',
                  icon: Icons.pause_circle_outline,
                ),
              ),
              const SizedBox(width: Sentin8Spacing.md),
              Expanded(
                child: MetricTile(
                  label: 'Claimed',
                  value: '${s.claimed}',
                  caption: 'someone owns the decision',
                  icon: Icons.person_outline,
                  color: serv8Accent,
                ),
              ),
              const SizedBox(width: Sentin8Spacing.md),
              Expanded(
                child: MetricTile(
                  label: 'Overdue',
                  value: '${s.overdue}',
                  caption: 'past the decision deadline',
                  icon: Icons.alarm,
                  color: s.overdue == 0
                      ? Sentin8Colors.success
                      : Sentin8Colors.error,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Sentin8Spacing.lg),
        AsyncView<List<ParkedGate>>(
          future: _parked,
          onRetry: () => setState(_reload),
          isEmpty: (g) => g.isEmpty,
          emptyHint: 'Nothing is waiting for a decision.',
          builder: (context, gates) => Panel(
            title: 'Gates (${gates.length})',
            child: Column(
              children: [
                for (final g in gates)
                  _GateRow(
                    gate: g,
                    onClaim: () => _claim(g),
                    onApprove: () => _decide(g, true),
                    onReject: () => _decide(g, false),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Sentin8Spacing.lg),
        AsyncView<List<GateDecision>>(
          future: _ledger,
          onRetry: () => setState(_reload),
          isEmpty: (d) => d.isEmpty,
          emptyHint: 'No decisions recorded.',
          builder: (context, rows) => Panel(
            title: 'Recent decisions (${rows.length})',
            child: Column(
              children: [for (final d in rows) _DecisionRow(decision: d)],
            ),
          ),
        ),
      ],
    );
  }
}

class _GateRow extends StatelessWidget {
  const _GateRow({
    required this.gate,
    required this.onClaim,
    required this.onApprove,
    required this.onReject,
  });

  final ParkedGate gate;
  final VoidCallback onClaim;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final hot = gate.overdue;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sentin8Spacing.sm),
      decoration: BoxDecoration(
        border: const Border(
          bottom: BorderSide(color: Sentin8Colors.border),
        ),
        color: hot ? Sentin8Colors.error.withValues(alpha: 0.04) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              gate.overdue ? Icons.alarm_on : Icons.lock_clock,
              size: 18,
              color: gate.overdue
                  ? Sentin8Colors.error
                  : Sentin8Colors.textSecondary,
            ),
          ),
          const SizedBox(width: Sentin8Spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(gate.action,
                        style: Sentin8Text.bodyMedium
                            .copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(width: Sentin8Spacing.sm),
                    _RiskChip(risk: gate.riskClass),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${gate.agentName} on ${gate.recordRef}'
                  '${gate.reason == null ? '' : ' · ${humanise(gate.reason!)}'}',
                  style: Sentin8Text.labelSmall
                      .copyWith(color: Sentin8Colors.textSecondary),
                ),
                Text(
                  'for ${gate.audience}'
                  '${gate.claimed ? ' · claimed by ${gate.claimedBy}' : ''}'
                  '${gate.dueAt == null ? '' : ' · due ${ageOf(gate.dueAt)}'}'
                  '${gate.at == null ? '' : ' · parked ${ageOf(gate.at)} ago'}',
                  style: Sentin8Text.labelSmall.copyWith(
                    color: hot ? Sentin8Colors.error : Sentin8Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!gate.claimed)
            TextButton(
              onPressed: onClaim,
              child: const Text('Claim'),
            ),
          const SizedBox(width: Sentin8Spacing.xs),
          TextButton(
            onPressed: onReject,
            style: TextButton.styleFrom(foregroundColor: Sentin8Colors.error),
            child: const Text('Refuse'),
          ),
          const SizedBox(width: Sentin8Spacing.xs),
          FilledButton(
            onPressed: onApprove,
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }
}

class _RiskChip extends StatelessWidget {
  const _RiskChip({required this.risk});
  final String risk;

  @override
  Widget build(BuildContext context) {
    final color = switch (risk) {
      'financial' || 'production' => Sentin8Colors.error,
      'identity' || 'security' => Sentin8Colors.warning,
      'write' => serv8Accent,
      _ => Sentin8Colors.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(humanise(risk),
          style: Sentin8Text.labelSmall.copyWith(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          )),
    );
  }
}

class _DecisionRow extends StatelessWidget {
  const _DecisionRow({required this.decision});
  final GateDecision decision;

  @override
  Widget build(BuildContext context) {
    final approved = decision.result == 'allow' || decision.result == 'approved';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Sentin8Colors.border)),
      ),
      child: Row(
        children: [
          Icon(
            approved ? Icons.check_circle_outline : Icons.cancel_outlined,
            size: 16,
            color: approved ? Sentin8Colors.success : Sentin8Colors.error,
          ),
          const SizedBox(width: Sentin8Spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${decision.action} · ${decision.agentName}',
                    style: Sentin8Text.bodyMedium),
                Text(
                  '${decision.riskClass}'
                  '${decision.recordRef == null ? '' : ' · ${decision.recordRef}'}'
                  '${decision.reason == null ? '' : ' · ${decision.reason}'}',
                  style: Sentin8Text.labelSmall
                      .copyWith(color: Sentin8Colors.textSecondary),
                ),
              ],
            ),
          ),
          Text(ageOf(decision.at),
              style: Sentin8Text.labelSmall
                  .copyWith(color: Sentin8Colors.textSecondary)),
        ],
      ),
    );
  }
}

class _DecisionDialog extends StatefulWidget {
  const _DecisionDialog({required this.approved, required this.gate});
  final bool approved;
  final ParkedGate gate;

  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.approved ? 'Approve this gate?' : 'Refuse this gate?'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KeyValue('Action', widget.gate.action),
            KeyValue('Agent', widget.gate.agentName),
            KeyValue('Record', widget.gate.recordRef, mono: true),
            KeyValue('Risk class', humanise(widget.gate.riskClass)),
            if (widget.gate.reason != null)
              KeyValue('Parked because', humanise(widget.gate.reason!)),
            const SizedBox(height: Sentin8Spacing.md),
            TextField(
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Note',
                helperText: widget.approved
                    ? 'Recorded on the decision. Optional.'
                    : 'Required: a refusal must say why.',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: widget.approved
              ? null
              : FilledButton.styleFrom(backgroundColor: Sentin8Colors.error),
          onPressed: () {
            final note = _note.text.trim();
            if (!widget.approved && note.isEmpty) return;
            Navigator.of(context).pop(note);
          },
          child: Text(widget.approved ? 'Approve' : 'Refuse'),
        ),
      ],
    );
  }
}

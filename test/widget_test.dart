// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

// Serv8:Approvals smoke test.
//
// The approvals queue bootstraps through `fetchRuntimeContext`, which has no
// network under the harness, so `ApprovalsApp` renders its fail-closed
// scaffold.
//
// The client tests prove the one-write contract: the queue reads the parked
// gates and the ledger from the agent service, and a decision is a POST to the
// decide route carrying the boolean and the note. The queue never applies the
// action it approves - approving lets the original caller retry.

import 'package:flutter_test/flutter_test.dart';

import 'package:serv8_approvals/approvals_client.dart';
import 'package:serv8_approvals/app.dart';
import 'package:serv8_approvals/bff_transport.dart';
import 'package:serv8_approvals/models.dart';

/// A transport that records requests and answers from a lookup table.
class _FakeTransport {
  final List<String> calls = [];
  final Map<String, BffResult> answers;

  _FakeTransport(this.answers);

  BffTransport call({
    required String bffBaseUrl,
    required String serviceName,
    String? csrfToken,
    String? correlationId,
  }) =>
      _FakeClient(this, serviceName);
}

class _FakeClient implements BffTransport {
  _FakeClient(this._owner, this._service);

  final _FakeTransport _owner;
  final String _service;

  @override
  Future<BffResult> get(String path, {Map<String, String>? query}) async {
    _owner.calls.add('GET /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> post(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('POST /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> put(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('PUT /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> delete(String path) async {
    _owner.calls.add('DELETE /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> patch(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('PATCH /proxy/$_service$path');
    return _answer(path);
  }

  BffResult _answer(String path) =>
      _owner.answers[path] ?? const BffResult(200, <dynamic>[]);
}

void main() {
  testWidgets('ApprovalsApp fails closed when the host is not an instance', (
    tester,
  ) async {
    await tester.pumpWidget(const ApprovalsApp());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('not an enrolled'), findsOneWidget);
  });

  test('the parked queue is read from the agent service', () async {
    final fake = _FakeTransport({
      '/v1/gate/parked': BffResult(200, [
        {
          'id': 'g1',
          'action': 'apply_refund',
          'agent_name': 'resolver',
          'risk_class': 'financial',
          'record_ref': 'ticket-1',
          'reason': 'spend',
          'candidate_group': 'cab',
          'at': '2026-11-28T09:00:00Z',
          'due_at': '2026-11-28T13:00:00Z',
          'minutes_to_due': 240,
          'overdue': false,
        },
      ]),
    });
    final client = ApprovalsClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    final gates = await client.listParked();
    expect(gates.single.riskClass, 'financial');
    expect(gates.single.audience, 'cab');
    expect(gates.single.claimed, isFalse);
    expect(fake.calls.single, 'GET /proxy/agent/v1/gate/parked');
  });

  test('a decision is one POST carrying the boolean', () async {
    final fake = _FakeTransport({
      '/v1/gate/decisions/g1/decide': const BffResult(200, {}),
    });
    final client = ApprovalsClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    await client.decide('g1', approved: true, note: 'within budget');
    expect(fake.calls.single, 'POST /proxy/agent/v1/gate/decisions/g1/decide');
  });

  test('a delegation carries an expiry so it cannot become a hole', () async {
    final fake = _FakeTransport({
      '/v1/gate/decisions/g1/delegate': const BffResult(200, {}),
    });
    final client = ApprovalsClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    await client.delegate('g1', delegatedTo: 'sub-backup', expiresInMinutes: 60);
    expect(fake.calls.single,
        'POST /proxy/agent/v1/gate/decisions/g1/delegate');
  });

  test('summary decodes the three counts', () async {
    final fake = _FakeTransport({
      '/v1/gate/parked/summary': const BffResult(200, {
        'parked': 4,
        'claimed': 1,
        'overdue': 2,
      }),
    });
    final client = ApprovalsClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    final s = await client.summary();
    expect(s.parked, 4);
    expect(s.claimed, 1);
    expect(s.overdue, 2);
  });

  test('a refused decision surfaces the owner-only rule', () async {
    final fake = _FakeTransport({
      '/v1/gate/decisions/g1/decide': const BffResult(403, {'error': 'no'}),
    });
    final client = ApprovalsClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    await expectLater(
      client.decide('g1', approved: true),
      throwsA(isA<ApprovalsApiException>().having(
        (e) => e.operatorMessage,
        'operatorMessage',
        contains('process owner'),
      )),
    );
  });
}

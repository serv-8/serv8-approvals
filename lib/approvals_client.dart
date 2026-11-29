// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Serv8:Approvals's typed BFF client.
///
/// The approval queue talks to exactly one service: `agent`. Every call is
/// either a read of the parked queue and its ledger, or a decision on one gate.
/// The app has no other write path, which is why it requests the narrowest
/// scope set of any serv8 app (`service-registration.json`).
library;

import 'bff_transport.dart';
import 'models.dart';

/// The one service the approvals queue reads and writes.
class ApprovalsClient {
  ApprovalsClient({
    required String bffBaseUrl,
    String? csrfToken,
    String? correlationId,
    TransportFactory? transport,
  })  : _bffBaseUrl = bffBaseUrl,
        _csrf = csrfToken,
        _correlationId = correlationId,
        _transport = transport ?? defaultTransport;

  final String _bffBaseUrl;
  final String? _csrf;
  final String? _correlationId;
  final TransportFactory _transport;

  BffTransport _agent() => _transport(
        bffBaseUrl: _bffBaseUrl,
        serviceName: 'agent',
        csrfToken: _csrf,
        correlationId: _correlationId,
      );

  /// `GET /v1/gate/parked/summary`
  Future<ParkedSummary> summary() async {
    final r = await _agent().get('/v1/gate/parked/summary');
    return ParkedSummary.fromJson(_one(r));
  }

  /// `GET /v1/gate/parked`
  Future<List<ParkedGate>> listParked() async {
    final r = await _agent().get('/v1/gate/parked');
    return _list(r, ParkedGate.fromJson);
  }

  /// `GET /v1/gate/decisions`
  Future<List<GateDecision>> listDecisions({
    String? agent,
    int limit = 100,
  }) async {
    final r = await _agent().get('/v1/gate/decisions', query: {
      if (agent != null) 'agent': agent,
      'limit': '$limit',
    });
    return _list(r, GateDecision.fromJson);
  }

  /// `POST /v1/gate/decisions/{id}/claim` - take the gate as your own before
  /// deciding it, so two approvers do not race.
  Future<void> claim(String id, {String? candidateGroup}) async {
    final r = await _agent().post('/v1/gate/decisions/$id/claim', body: {
      if (candidateGroup != null) 'candidate_group': candidateGroup,
    });
    _ensureOk(r);
  }

  /// `POST /v1/gate/decisions/{id}/decide` - the recorded human decision.
  Future<void> decide(String id, {required bool approved, String? note}) async {
    final r = await _agent().post('/v1/gate/decisions/$id/decide', body: {
      'approved': approved,
      if (note != null) 'note': note,
    });
    _ensureOk(r);
  }

  /// `POST /v1/gate/decisions/{id}/delegate` - hand a gate to someone who can
  /// actually decide it, with an expiry so a delegation never becomes a hole.
  Future<void> delegate(
    String id, {
    required String delegatedTo,
    int? expiresInMinutes,
  }) async {
    final r = await _agent().post('/v1/gate/decisions/$id/delegate', body: {
      'delegated_to': delegatedTo,
      if (expiresInMinutes != null) 'expires_in_minutes': expiresInMinutes,
    });
    _ensureOk(r);
  }

  /// `POST /v1/gate/decisions/{id}/suspend` - stop the action without deciding
  /// it; used when the decision needs more evidence.
  Future<void> suspend(String id, {required String reason}) async {
    final r = await _agent().post('/v1/gate/decisions/$id/suspend', body: {
      'reason': reason,
    });
    _ensureOk(r);
  }
}

void _ensureOk(BffResult r) {
  if (r.ok) return;
  final body = r.body;
  final message =
      body is Map ? (body['message'] ?? body['error'] ?? '$body') : '$body';
  throw ApprovalsApiException('$message', r.status);
}

List<T> _list<T>(BffResult r, T Function(Map<String, dynamic>) build) {
  _ensureOk(r);
  final body = r.body;
  final raw = body is List
      ? body
      : body is Map
          ? (body['items'] ?? body['rows'] ?? body['data'])
          : null;
  if (raw is! List) return const [];
  return raw.whereType<Map<String, dynamic>>().map(build).toList();
}

Map<String, dynamic> _one(BffResult r) {
  _ensureOk(r);
  final body = r.body;
  if (body is Map<String, dynamic>) {
    final inner = body['data'];
    if (inner is Map<String, dynamic>) return inner;
    return body;
  }
  throw ApprovalsApiException(
      'expected one object, got ${body.runtimeType}', r.status);
}

/// A refused or failed call.
class ApprovalsApiException implements Exception {
  final String message;
  final int status;

  const ApprovalsApiException(this.message, this.status);

  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;

  String get operatorMessage => isForbidden
      ? 'Only the process owner or a delegated approver may decide this gate.'
      : message;

  @override
  String toString() => 'ApprovalsApiException($status): $message';
}

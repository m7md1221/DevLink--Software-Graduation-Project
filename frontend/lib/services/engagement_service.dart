import '../l10n/language.dart';
import 'dart:convert';

import '../api_config.dart';
import 'auth_http.dart' as http;
import 'project_service.dart' show ProjectResponse;

class EngagementStatus {
  static const active = 'Active';
  static const delivered = 'Delivered';
  static const completed = 'Completed';
  static const cancelled = 'Cancelled';
}

class CriterionStatus {
  static const open = 'Open';
  static const inReview = 'InReview';
  static const needsRevision = 'NeedsRevision';
  static const accepted = 'Accepted';
}

/// One answer per requirement still open, plus an overall note.
class DeliveryDraft {
  String note = '';
  final Map<int, String> claims = {};
  final Map<int, String> evidence = {};

  Map<String, dynamic> toJson(Iterable<int> criterionIds) => {
        'note': note.trim(),
        'items': [
          for (final id in criterionIds)
            if (claims[id] != null) {'criterionId': id, 'claim': claims[id], 'evidence': (evidence[id] ?? '').trim()},
        ],
      };
}

/// The customer's decision on each requirement in a delivery.
class ReviewDraft {
  final Map<int, String> decisions = {};
  final Map<int, String> notes = {};
  final Set<int> waived = {};

  Map<String, dynamic> toJson(Iterable<int> criterionIds) => {
        'items': [
          for (final id in criterionIds)
            if (decisions[id] != null)
              {
                'criterionId': id,
                'decision': decisions[id],
                'note': (notes[id] ?? '').trim().isEmpty ? null : notes[id]!.trim(),
                'waive': waived.contains(id),
              },
        ],
      };
}

class EngagementService {
  static Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}/api/Engagements$path');

  static const _json = {'Content-Type': 'application/json'};

  static Future<ProjectResponse> _send(Future<dynamic> request) async {
    try {
      final response = await request;
      final decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
      return ProjectResponse(response.statusCode, decoded is Map<String, dynamic> ? decoded : <String, dynamic>{});
    } catch (_) {
      return const ProjectResponse(0, {'message': "We couldn't reach DevLink. Check your connection and try again."});
    }
  }

  static Future<ProjectResponse> mine() => _send(http.get(_uri('/mine')));

  /// The caller's own agreed amounts (P16). Reporting only: DevLink does not process payments.
  static Future<ProjectResponse> myTotals() => _send(http.get(_uri('/totals')));

  /// Admins only: agreed amounts across the platform, by state, domain and month (P16).
  static Future<ProjectResponse> adminFinance() => _send(http.get(Uri.parse('${ApiConfig.baseUrl}/api/Admin/finance')));

  /// Admins only: system health (API, database, live connections, sessions, email queue, AI, security counts).
  static Future<ProjectResponse> adminHealth() => _send(http.get(Uri.parse('${ApiConfig.baseUrl}/api/Admin/health')));

  /// Admins only: open engagements that used both revision rounds or have a cancellation request.
  static Future<ProjectResponse> needingHelp() => _send(http.get(Uri.parse('${ApiConfig.baseUrl}/api/Admin/engagements')));

  // Admin dispute tools (P15).
  static Uri _case(int id, String tail) => Uri.parse('${ApiConfig.baseUrl}/api/Admin/engagements/$id/$tail');

  static Future<ProjectResponse> adminCase(int id) => _send(http.get(_case(id, 'case')));

  static Future<ProjectResponse> addAdminNote(int id, String text) =>
      _send(http.post(_case(id, 'notes'), headers: _json, body: jsonEncode({'text': text.trim()})));

  static Future<ProjectResponse> messageBothParties(int id, String text) =>
      _send(http.post(_case(id, 'message'), headers: _json, body: jsonEncode({'text': text.trim()})));

  static Future<ProjectResponse> recordDecision(int id, {required String kind, int? criterionId, required String text}) => _send(http.post(
      _case(id, 'decisions'),
      headers: _json,
      body: jsonEncode({'kind': kind, if (criterionId != null) 'criterionId': criterionId, 'text': text.trim()})));

  static Future<ProjectResponse> get(int id) => _send(http.get(_uri('/$id')));

  static Future<ProjectResponse> deliver(int id, DeliveryDraft draft, Iterable<int> criterionIds) =>
      _send(http.post(_uri('/$id/deliveries'), headers: _json, body: jsonEncode(draft.toJson(criterionIds))));

  static Future<ProjectResponse> review(int id, ReviewDraft draft, Iterable<int> criterionIds) =>
      _send(http.post(_uri('/$id/review'), headers: _json, body: jsonEncode(draft.toJson(criterionIds))));

  static Future<ProjectResponse> submitReview(int id, {required int rating, required String comment}) =>
      _send(http.post(_uri('/$id/reviews'), headers: _json, body: jsonEncode({'rating': rating, 'comment': comment.trim()})));

  static Future<ProjectResponse> messages(int id, {int? after}) => _send(http.get(_uri('/$id/messages${after == null ? '' : '?after=$after'}')));

  static Future<ProjectResponse> sendMessage(int id, String body) =>
      _send(http.post(_uri('/$id/messages'), headers: _json, body: jsonEncode({'body': body.trim()})));

  static Future<ProjectResponse> markMessagesRead(int id, int lastSeenId) =>
      _send(http.post(_uri('/$id/messages/read'), headers: _json, body: jsonEncode({'lastSeenId': lastSeenId})));

  /// Unread messages across all of the caller's engagements; 0 when it can't be loaded.
  static Future<int> unreadMessages() async {
    final result = await _send(http.get(_uri('/messages/unread')));
    return result.ok ? (result.body['total'] as int? ?? 0) : 0;
  }

  static Future<ProjectResponse> scopeChanges(int id) => _send(http.get(_uri('/$id/changes')));

  /// [change] carries kind (Add, Edit, Remove or Terms), criterionId, text, newAmount, extraDays and reason.
  static Future<ProjectResponse> proposeScopeChange(int id, Map<String, dynamic> change) =>
      _send(http.post(_uri('/$id/changes'), headers: _json, body: jsonEncode(change)));

  /// [action] is accept, decline or withdraw.
  static Future<ProjectResponse> answerScopeChange(int id, int changeId, String action) =>
      _send(http.post(_uri('/$id/changes/$changeId/$action'), headers: _json, body: '{}'));

  static Future<ProjectResponse> requestCancellation(int id, String reason) =>
      _send(http.post(_uri('/$id/cancellation'), headers: _json, body: jsonEncode({'reason': reason.trim()})));

  static Future<ProjectResponse> answerCancellation(int id, {required bool agree}) =>
      _send(http.post(_uri('/$id/cancellation/${agree ? 'agree' : 'decline'}'), headers: _json, body: '{}'));

  static Future<ProjectResponse> adminCancel(int id, String reason) =>
      _send(http.post(_uri('/$id/admin-cancel'), headers: _json, body: jsonEncode({'reason': reason.trim()})));

  static Future<ProjectResponse> showInPortfolio(int id, String note) =>
      _send(http.put(_uri('/$id/portfolio'), headers: _json, body: jsonEncode({'note': note.trim()})));

  static Future<ProjectResponse> hideFromPortfolio(int id) => _send(http.delete(_uri('/$id/portfolio')));

  /// The customer keeps a completed engagement off the programmer's portfolio, or allows it again.
  static Future<ProjectResponse> setPortfolioHidden(int id, bool hidden) =>
      _send(hidden ? http.put(_uri('/$id/portfolio/hidden')) : http.delete(_uri('/$id/portfolio/hidden')));

  /// A programmer's completed engagements and verified portfolio, from their public profile.
  static Future<({List<Map<String, dynamic>> completed, List<Map<String, dynamic>> portfolio})> recordFor(int programmerId) async {
    final result = await _send(http.get(Uri.parse('${ApiConfig.baseUrl}/api/ProgrammerProfile/$programmerId')));
    List<Map<String, dynamic>> list(String key) => result.ok ? ((result.body[key] as List?) ?? []).cast<Map<String, dynamic>>() : [];
    return (completed: list('completedEngagements'), portfolio: list('portfolio'));
  }

  /// A programmer's completed engagements, from their public profile.
  static Future<List<Map<String, dynamic>>> completedFor(int programmerId) async {
    final result = await _send(http.get(Uri.parse('${ApiConfig.baseUrl}/api/ProgrammerProfile/$programmerId')));
    if (!result.ok) return [];
    return ((result.body['completedEngagements'] as List?) ?? []).cast<Map<String, dynamic>>();
  }
}

/// "3/6 accepted".
String acceptedLabel(int accepted, int total) => trf('{a}/{b} accepted', {'a': accepted, 'b': total});

/// "Criteria met 5/6".
String criteriaMetLabel(int met, int total) => trf('Criteria met {n}', {'n': '$met/$total'});

/// "4.5 from 3 reviews", or "New on DevLink" before the first visible review.
String ratingLabel(num? average, int count) =>
    average == null || count == 0
        ? tr('New on DevLink')
        : trf(count == 1 ? '{avg} from 1 review' : '{avg} from {n} reviews', {'avg': average.toStringAsFixed(1), 'n': count});

import 'dart:convert';

import '../api_config.dart';
import 'auth_http.dart' as http;

/// An AI answer: either a suggestion (advisory, never saved by itself) or a calm "unavailable".
class AiAnswer {
  final Map<String, dynamic>? suggestion;
  final String? message;

  const AiAnswer.suggestion(Map<String, dynamic> this.suggestion) : message = null;
  const AiAnswer.unavailable([this.message]) : suggestion = null;

  bool get available => suggestion != null;
}

class AiApi {
  static Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}/api/Ai$path');
  static const _json = {'Content-Type': 'application/json'};

  static Future<bool>? _status;

  /// Whether the server has an AI key. Any failure counts as "no", so AI buttons stay hidden offline.
  static Future<bool> available() => _status ??= _readStatus();

  static void forget() => _status = null;

  static Future<bool> _readStatus() async {
    try {
      final response = await http.get(_uri('/status'));
      if (response.statusCode != 200) {
        _status = null;
        return false;
      }
      return (jsonDecode(response.body) as Map<String, dynamic>)['available'] == true;
    } catch (_) {
      _status = null;
      return false;
    }
  }

  static Future<AiAnswer> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await http.post(_uri(path), headers: _json, body: jsonEncode(body));
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      if (response.statusCode == 200 && map['available'] == true && map['suggestion'] is Map<String, dynamic>) {
        return AiAnswer.suggestion(map['suggestion'] as Map<String, dynamic>);
      }
      // 200 without a suggestion carries the reason, for example that the assistant is busy.
      if (const {200, 400, 409, 429}.contains(response.statusCode)) return AiAnswer.unavailable(map['message'] as String?);
      return const AiAnswer.unavailable();
    } catch (_) {
      return const AiAnswer.unavailable();
    }
  }

  static Future<AiAnswer> scopeCoach(String idea, String language) =>
      _post('/scope-coach', {'idea': idea.trim(), 'language': language});

  /// items: criterionId, claim (or null) and the evidence typed so far.
  static Future<AiAnswer> precheck(int engagementId, List<Map<String, dynamic>> items, String language) =>
      _post('/engagements/$engagementId/precheck', {'items': items, 'language': language});

  static Future<AiAnswer> reviewSummary(int engagementId, String language) =>
      _post('/engagements/$engagementId/review-summary', {'language': language});

  static Future<AiAnswer> changeDraft(int engagementId, String idea, String language) =>
      _post('/engagements/$engagementId/change-draft', {'idea': idea.trim(), 'language': language});

  static Future<AiAnswer> mediationBrief(int engagementId) => _post('/engagements/$engagementId/mediation-brief', {});
}

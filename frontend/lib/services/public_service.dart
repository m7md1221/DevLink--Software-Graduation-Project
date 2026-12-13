import 'dart:convert';

import '../api_config.dart';
import '../demo/demo_content.dart';
import 'auth_http.dart' as http;

/// The landing page's counters. Live from the server; the demo boost is added only while DEMO_CONTENT is on.
class PublicStats {
  final int projects;
  final int requirementsAccepted;
  final int programmers;
  final int completedEngagements;

  const PublicStats(
      {required this.projects,
      required this.requirementsAccepted,
      required this.programmers,
      required this.completedEngagements});

  static int _read(Map<String, dynamic> json, String key) =>
      ((json[key] as num?)?.toInt() ?? 0) +
      (kDemoContent ? demoStatsBoost[key] ?? 0 : 0);

  factory PublicStats.fromJson(Map<String, dynamic> json) => PublicStats(
        projects: _read(json, 'projects'),
        requirementsAccepted: _read(json, 'requirementsAccepted'),
        programmers: _read(json, 'programmers'),
        completedEngagements: _read(json, 'completedEngagements'),
      );
}

class PublicApi {
  /// Null when the server cannot be reached; the landing then hides the counters instead of showing zeros.
  static Future<PublicStats?> stats() async {
    try {
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/api/Public/stats'));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      return json is Map<String, dynamic> && json.containsKey('projects')
          ? PublicStats.fromJson(json)
          : null;
    } catch (_) {
      return null;
    }
  }
}

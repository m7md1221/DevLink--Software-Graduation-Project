import 'package:flutter/foundation.dart';

class ApiConfig {
  /// Set at build time for the phone demo: `--dart-define=API_BASE_URL=http://<laptop LAN IP>:5133` (docs/MOBILE_SETUP.md).
  static const String _fromBuild = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_fromBuild.isNotEmpty) {
      return _fromBuild.endsWith('/') ? _fromBuild.substring(0, _fromBuild.length - 1) : _fromBuild;
    }
    if (kIsWeb) {
      return 'http://localhost:5133';
    }

    // The Android emulator reaches the host machine at 10.0.2.2.
    return 'http://10.0.2.2:5133';
  }
}

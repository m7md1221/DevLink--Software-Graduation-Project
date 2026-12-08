import 'package:url_launcher/url_launcher.dart';

import 'auth_http.dart' as http;
import 'file_pick.dart';

enum DocumentOutcome { opened, saved, cancelled, failed }

/// Opens a single-use CV or certificate link.
///
/// The browser opens it itself: its binding cookie proves it holds the session. The mobile app has no cookie jar, so it
/// downloads the file with its own session (the access token goes with the request) and asks where to save it.
Future<DocumentOutcome> openPrivateDocument(String url, {required String fallbackName}) async {
  if (!usesSystemFilePicker) {
    return await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication) ? DocumentOutcome.opened : DocumentOutcome.failed;
  }
  final response = await http.get(Uri.parse(url));
  if (response.statusCode != 200 || response.bodyBytes.isEmpty) return DocumentOutcome.failed;
  final name = fileNameFromDisposition(response.headers['content-disposition']) ?? fallbackName;
  final type = response.headers['content-type']?.split(';').first.trim();
  final saved = await saveDownloaded(name, response.bodyBytes, mimeType: type == null || type.isEmpty ? 'application/octet-stream' : type);
  return saved ? DocumentOutcome.saved : DocumentOutcome.cancelled;
}

/// The file name from a Content-Disposition header (`filename*=UTF-8''…` first, then `filename="…"`), without any path.
String? fileNameFromDisposition(String? header) {
  if (header == null) return null;
  String? name;
  final star = RegExp(r"filename\*\s*=\s*UTF-8''([^;]+)", caseSensitive: false).firstMatch(header);
  if (star != null) {
    try {
      name = Uri.decodeComponent(star.group(1)!.trim());
    } catch (_) {
      name = null;
    }
  }
  name ??= RegExp(r'filename\s*=\s*"?([^";]+)"?', caseSensitive: false).firstMatch(header)?.group(1)?.trim();
  if (name == null || name.isEmpty) return null;
  final base = name.split(RegExp(r'[\\/]')).last;
  return base.isEmpty ? null : base;
}

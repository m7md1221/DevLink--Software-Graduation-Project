import 'dart:convert';

import 'package:devlink/services/api_service.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AuthHttp previous;
  final requests = <http.Request>[];

  void serve(Future<http.Response> Function(http.Request) handler) {
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        requests.add(request);
        return handler(request);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  }

  setUp(() {
    previous = AuthHttp.instance;
    requests.clear();
  });

  tearDown(() => AuthHttp.instance = previous);

  test('asks for a single-use link instead of opening the direct document route', () async {
    serve((_) async => http.Response(jsonEncode({'url': 'http://localhost:5133/api/Files/download?t=abc', 'expiresInSeconds': 60}), 200));

    final result = await ApiService.programmerDocumentLink(12, 'cv');

    expect(result.success, isTrue);
    expect(result.data!['url'], 'http://localhost:5133/api/Files/download?t=abc');
    expect(requests.single.method, 'POST');
    expect(requests.single.url.path, '/api/ProgrammerProfile/12/cv/link');
  });

  test('passes on the reason when the server refuses', () async {
    serve((_) async => http.Response(jsonEncode({'message': "You can't view this document"}), 403));

    final result = await ApiService.programmerDocumentLink(12, 'certificate');

    expect(result.success, isFalse);
    expect(result.message, "You can't view this document");
    expect(requests.single.url.path, '/api/ProgrammerProfile/12/certificate/link');
  });

  test('gives a plain message when the server cannot be reached', () async {
    serve((_) async => throw http.ClientException('offline'));

    final result = await ApiService.programmerDocumentLink(12, 'cv');

    expect(result.success, isFalse);
    expect(result.message, contains("Couldn't reach DevLink"));
  });
}

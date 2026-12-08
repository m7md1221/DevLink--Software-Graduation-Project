import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/errors.dart' show GeneralError;
import 'package:signalr_netcore/signalr_client.dart';

import '../api_config.dart';
import '../l10n/language.dart';
import 'auth_http.dart';

/// One event from the server: a new message (with its data), or a hint to reload unread counts or notifications.
class RealtimeEvent {
  final String type;
  final Map<String, dynamic>? data;

  const RealtimeEvent(this.type, [this.data]);

  static const message = 'message';
  static const unread = 'unread';
  static const notification = 'notification';

  /// A support request changed: a new one (admins) or an admin reply (the member who asked).
  static const support = 'support';

  /// Sent after the connection comes back, so screens can fetch what they missed.
  static const reconnected = 'reconnected';
}

/// The live connection to the server (P14). Screens listen to [events] and keep polling slowly as a fallback;
/// while [connected] is false they poll at their normal rate.
///
/// The access token goes only in the WebSocket URL's `access_token` query, as browsers cannot send headers there.
/// No logger is passed to the client library, because its logs would print that URL.
class Realtime {
  Realtime._();

  static final Realtime instance = Realtime._();

  final ValueNotifier<bool> connected = ValueNotifier(false);
  final _events = StreamController<RealtimeEvent>.broadcast();
  Stream<RealtimeEvent> get events => _events.stream;

  HubConnection? _hub;
  bool _starting = false;
  Timer? _retry;

  /// Opens the connection if there is a session and it is not open yet. Safe to call from every screen.
  void ensureStarted() {
    final auth = AuthHttp.instance;
    if (_hub != null || _starting || !auth.hasSession) return;
    auth.onSessionCleared = () => unawaited(stop());
    _starting = true;
    unawaited(_start().whenComplete(() => _starting = false));
  }

  Future<void> _start() async {
    final hub = HubConnectionBuilder()
        .withUrl(
          '${ApiConfig.baseUrl}/hubs/devlink',
          options: HttpConnectionOptions(
            transport: HttpTransportType.WebSockets,
            skipNegotiation: true,
            requestTimeout: 10000,
            accessTokenFactory: () async => await AuthHttp.instance.freshAccessToken() ?? '',
          ),
        )
        .withAutomaticReconnect(retryDelays: [0, 2000, 10000, 30000])
        .build();

    hub.on(RealtimeEvent.message, (args) {
      final data = args != null && args.isNotEmpty ? args.first : null;
      if (data is Map) _events.add(RealtimeEvent(RealtimeEvent.message, data.cast<String, dynamic>()));
    });
    hub.on(RealtimeEvent.unread, (_) => _events.add(const RealtimeEvent(RealtimeEvent.unread)));
    hub.on(RealtimeEvent.notification, (_) => _events.add(const RealtimeEvent(RealtimeEvent.notification)));
    hub.on(RealtimeEvent.support, (_) => _events.add(const RealtimeEvent(RealtimeEvent.support)));
    hub.onreconnecting(({error}) => connected.value = false);
    hub.onreconnected(({connectionId}) {
      connected.value = true;
      _events.add(const RealtimeEvent(RealtimeEvent.reconnected));
    });
    hub.onclose(({error}) {
      if (!identical(_hub, hub)) return;
      _hub = null;
      connected.value = false;
      _scheduleRetry();
    });

    _hub = hub;
    try {
      await hub.start();
      if (!identical(_hub, hub)) return;
      connected.value = true;
      _events.add(const RealtimeEvent(RealtimeEvent.reconnected));
    } catch (_) {
      if (identical(_hub, hub)) _hub = null;
      connected.value = false;
      _scheduleRetry();
    }
  }

  // After the automatic retries give up (or the first start fails), try again now and then; polling covers the gap.
  void _scheduleRetry() {
    _retry?.cancel();
    if (!AuthHttp.instance.hasSession) return;
    _retry = Timer(const Duration(seconds: 30), ensureStarted);
  }

  /// Lets widget tests play server events without a server.
  @visibleForTesting
  void debugEmit(RealtimeEvent event) => _events.add(event);

  Future<void> stop() async {
    _retry?.cancel();
    final hub = _hub;
    _hub = null;
    connected.value = false;
    try {
      await hub?.stop();
    } catch (_) {}
  }

  /// Sends a message over the live connection. Returns the saved message, throws [RealtimeRefusal] with the
  /// server's reason, or returns null when the connection is not usable (the caller then sends over HTTP).
  Future<Map<String, dynamic>?> sendMessage(int engagementId, String body) =>
      _invoke('SendMessage', [engagementId, body]);

  Future<Map<String, dynamic>?> _invoke(String method, List<Object> args) async {
    final hub = _hub;
    if (hub == null || !connected.value || hub.state != HubConnectionState.Connected) return null;
    try {
      final result = await hub.invoke(method, args: args).timeout(const Duration(seconds: 10));
      return result is Map ? result.cast<String, dynamic>() : null;
    } on GeneralError catch (e) {
      throw RealtimeRefusal(refusalText(e.message));
    } catch (_) {
      // The call may have reached the server, so sending again over HTTP could post it twice.
      throw RealtimeRefusal(tr('The connection dropped. Check the thread before you send it again.'));
    }
  }



  /// The server's own words from a hub error ("… HubException: Write a message first.").
  @visibleForTesting
  static String refusalText(String? error) {
    const marker = 'HubException: ';
    final text = error ?? '';
    final at = text.indexOf(marker);
    return at >= 0 ? text.substring(at + marker.length) : 'Something went wrong. Please try again.';
  }
}

class RealtimeRefusal implements Exception {
  final String message;
  const RealtimeRefusal(this.message);

  @override
  String toString() => message;
}

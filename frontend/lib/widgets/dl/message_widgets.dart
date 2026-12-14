import '../../l10n/language.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/engagement_service.dart';
import '../../services/project_service.dart' show ProjectResponse;
import '../../services/realtime_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import '../motion/dl_feedback.dart';
import 'engagement_widgets.dart';

/// The engagement's message thread for its two parties. New messages arrive over the live connection; it polls
/// every [pollEvery] while that is down, and once a minute as a safety net while it is up.
class DLMessageThread extends StatefulWidget {
  final int engagementId;
  final String otherName;
  final Duration pollEvery;

  const DLMessageThread({super.key, required this.engagementId, required this.otherName, this.pollEvery = const Duration(seconds: 5)});

  @override
  State<DLMessageThread> createState() => _DLMessageThreadState();
}

class _DLMessageThreadState extends State<DLMessageThread> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  // Messages that arrived while the thread was open; only these animate in.
  final Set<Object?> _fresh = {};
  Timer? _timer;
  StreamSubscription<RealtimeEvent>? _live;
  int _ticks = 0;
  bool _loading = true;
  bool _sending = false;
  bool _polling = false;
  bool _canSend = true;
  int _maxLength = 2000;
  int _markedRead = 0;
  String? _error;

  int get _lastId => _messages.isEmpty ? 0 : _messages.last['id'] as int? ?? 0;

  @override
  void initState() {
    super.initState();
    _fetch(initial: true);
    _timer = Timer.periodic(widget.pollEvery, (_) {
      if (Realtime.instance.connected.value && ++_ticks % _livePollEvery != 0) return;
      _fetch();
    });
    _live = Realtime.instance.events.listen(_onLive);
    Realtime.instance.ensureStarted();
  }

  // While connected, poll every 12th tick (once a minute at the default rate).
  static const _livePollEvery = 12;

  void _onLive(RealtimeEvent event) {
    if (event.type == RealtimeEvent.reconnected) {
      if (!_loading) _fetch();
      return;
    }
    final m = event.data;
    if (event.type != RealtimeEvent.message || m == null || m['engagementId'] != widget.engagementId) return;
    if (_messages.any((x) => x['id'] == m['id'])) return;
    setState(() {
      _fresh.add(m['id']);
      _messages.add({'id': m['id'], 'mine': m['mine'] == true, 'fromTeam': m['fromTeam'] == true, 'body': m['body'], 'createdAt': m['createdAt']});
      _messages.sort((x, y) => (x['id'] as int? ?? 0).compareTo(y['id'] as int? ?? 0));
    });
    _scrollToEnd();
    _markRead();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _live?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _fetch({bool initial = false}) async {
    if (_polling) return;
    _polling = true;
    final result = await EngagementService.messages(widget.engagementId, after: initial ? null : _lastId);
    _polling = false;
    if (!mounted) return;
    if (!result.ok) {
      setState(() {
        _loading = false;
        if (initial) _error = result.message;
      });
      return;
    }
    final fresh = ((result.body['messages'] as List?) ?? []).cast<Map<String, dynamic>>();
    final known = _messages.map((m) => m['id']).toSet();
    setState(() {
      _loading = false;
      _error = null;
      _canSend = result.body['canSend'] != false;
      _maxLength = result.body['maxLength'] as int? ?? _maxLength;
      final added = fresh.where((m) => !known.contains(m['id'])).toList();
      if (!initial) _fresh.addAll(added.map((m) => m['id']));
      _messages.addAll(added);
      // A send can finish while a poll is in flight, so keep the thread in id order.
      _messages.sort((x, y) => (x['id'] as int? ?? 0).compareTo(y['id'] as int? ?? 0));
    });
    if (fresh.isNotEmpty) _scrollToEnd();
    _markRead();
  }

  void _markRead() {
    final last = _lastId;
    if (last <= _markedRead) return;
    _markedRead = last;
    EngagementService.markMessagesRead(widget.engagementId, last);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    ProjectResponse result;
    try {
      final live = await Realtime.instance.sendMessage(widget.engagementId, text);
      result = live != null ? ProjectResponse(200, live) : await EngagementService.sendMessage(widget.engagementId, text);
    } on RealtimeRefusal catch (e) {
      result = ProjectResponse(400, {'message': e.message});
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (result.ok) {
        _input.clear();
        if (!_messages.any((m) => m['id'] == result.body['id'])) {
          _fresh.add(result.body['id']);
          _messages.add(result.body);
        }
      } else {
        _error = result.message;
      }
    });
    if (result.ok) {
      _scrollToEnd();
      _markRead();
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);
    return DLCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(trf('Only you and {name} see these messages. Plain text only.', {'name': widget.otherName}), style: muted),
          const SizedBox(height: DevLinkTokens.spaceMd),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: _loading
                ? const Padding(padding: EdgeInsets.all(DevLinkTokens.spaceLg), child: Center(child: CircularProgressIndicator()))
                : _messages.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceLg),
                        child: Text(tr('No messages yet. Ask about a requirement or share an update.'), style: muted, textAlign: TextAlign.center),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        shrinkWrap: true,
                        itemCount: _messages.length,
                        itemBuilder: (_, i) => DLMessageIn(
                          key: ValueKey('message-${_messages[i]['id']}'),
                          play: _fresh.contains(_messages[i]['id']),
                          fromEnd: _messages[i]['mine'] == true,
                          child: _bubble(_messages[i]),
                        ),
                      ),
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          if (_canSend)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    enabled: !_sending,
                    maxLength: _maxLength,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(labelText: tr('Message'), errorText: _error, counterText: ''),
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceSm),
                IconButton.filled(
                  tooltip: tr('Send message'),
                  onPressed: _sending ? null : _send,
                  style: IconButton.styleFrom(backgroundColor: context.cs.primary, foregroundColor: context.cs.onPrimary),
                  icon: Icon(Icons.send_rounded, color: _sending ? null : context.cs.onPrimary),
                ),
              ],
            )
          else
            Text(tr('This engagement was cancelled, so it takes no new messages.'), style: muted),
        ],
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m) {
    final mine = m['mine'] == true;
    // A DevLink admin's message to both parties (P15) looks different, so it is never mistaken for the other party's.
    final team = !mine && m['fromTeam'] == true;
    final scheme = context.cs;
    final fill = mine ? scheme.primaryContainer : team ? scheme.tertiaryContainer : scheme.surfaceContainerHigh;
    final ink = mine ? scheme.onPrimaryContainer : team ? scheme.onTertiaryContainer : scheme.onSurface;
    final sender = mine ? tr('You') : team ? tr('DevLink team') : widget.otherName;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXs),
          padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceSm),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (team) ...[
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.support_agent_rounded, size: 16, color: ink),
                  const SizedBox(width: DevLinkTokens.space2xs),
                  Text(tr('Message from the DevLink team'), style: context.tt.labelMedium?.copyWith(color: ink, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: DevLinkTokens.space2xs),
              ],
              Text(m['body'] as String? ?? '', textDirection: contentDirection(m['body'] as String? ?? ''), style: context.tt.bodyMedium?.copyWith(color: ink)),
              const SizedBox(height: DevLinkTokens.space2xs),
              Text('$sender · ${formatWhen(m['createdAt'] as String?)}',
                  style: context.tt.labelSmall?.copyWith(color: mine || team ? ink : scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps an icon with the number of unread engagement messages. Updated live; polled every 30 seconds while the
/// live connection is down and every 2 minutes while it is up.
class DLUnreadMessagesBadge extends StatefulWidget {
  final Widget child;

  const DLUnreadMessagesBadge({super.key, required this.child});

  @override
  State<DLUnreadMessagesBadge> createState() => _DLUnreadMessagesBadgeState();
}

class _DLUnreadMessagesBadgeState extends State<DLUnreadMessagesBadge> {
  Timer? _timer;
  StreamSubscription<RealtimeEvent>? _live;
  int _ticks = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (Realtime.instance.connected.value && ++_ticks % 4 != 0) return;
      _load();
    });
    _live = Realtime.instance.events
        .where((e) => e.type == RealtimeEvent.unread || e.type == RealtimeEvent.reconnected)
        .listen((_) => _load());
    Realtime.instance.ensureStarted();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _live?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final count = await EngagementService.unreadMessages();
    if (mounted && count != _count) setState(() => _count = count);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      value: _count > 0 ? (_count == 1 ? tr('1 unread message') : trf('{n} unread messages', {'n': _count})) : null,
      child: Badge(
        isLabelVisible: _count > 0,
        // A new unread message makes the count pop and roll to its new value.
        label: DLBump(
          value: _count,
          when: (before, now) => (now as int) > (before as int),
          child: DLAnimatedCount(value: _count, format: (n) => n > 99 ? '99+' : '$n'),
        ),
        child: widget.child,
      ),
    );
  }
}

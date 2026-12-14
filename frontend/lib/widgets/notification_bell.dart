import '../l10n/language.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../services/realtime_service.dart';
import '../pages/Common/engagement_page.dart';
import '../theme/dl_context.dart';
import '../theme/devlink_tokens.dart';
import 'motion/dl_feedback.dart';

class NotificationBell extends StatefulWidget {
  final int userId;
  final bool isDark;

  const NotificationBell({
    super.key,
    required this.userId,
    required this.isDark,
  });

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final MenuController _menuController = MenuController();
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  Timer? _timer;
  StreamSubscription<RealtimeEvent>? _live;
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();

    // New notifications arrive over the live connection. Poll every 30 seconds while it is down, every 2 minutes while up.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (Realtime.instance.connected.value && ++_ticks % 4 != 0) return;
      _loadNotifications();
    });
    _live = Realtime.instance.events
        .where((e) => e.type == RealtimeEvent.notification || e.type == RealtimeEvent.reconnected)
        .listen((_) => _loadNotifications());
    Realtime.instance.ensureStarted();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _live?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    final list = await NotificationService.getNotifications(widget.userId);
    if (!mounted) return;
    setState(() {
      _notifications = list;
      _unreadCount = list.where((n) => !n.isRead).length;
    });
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'like':
        return Icons.favorite_rounded;
      case 'comment':
        return Icons.comment_rounded;
      case 'accepted':
        return Icons.check_circle_rounded;
      case 'approved':
        return Icons.check_circle_outline_rounded;
      case 'engagement':
        return Icons.work_outline_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'like':
        return context.cs.error;
      case 'comment':
        return context.cs.primary;
      case 'accepted':
        return context.dl.success;
      case 'approved':
        return context.cs.primary;
      default:
        return context.cs.primary;
    }
  }

  // ✅ دالة لتعليم كل الإشعارات كمقروءة أول ما تفتح القائمة
  Future<void> _markAllAsRead() async {
    for (var notif in _notifications) {
      if (!notif.isRead) {
        await NotificationService.markAsRead(notif.id);
      }
    }
    _loadNotifications();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.cs.surfaceContainerLowest;
    final textColor = context.cs.onSurface;
    final subTextColor = context.cs.onSurfaceVariant;
    final dividerColor = context.cs.outlineVariant;

    return MenuAnchor(
      controller: _menuController,
      alignmentOffset: const Offset(-290, 10),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(bgColor),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            side: BorderSide(color: context.cs.outlineVariant),
          ),
        ),
        elevation: const WidgetStatePropertyAll(15),
      ),
      menuChildren: [
        Container(
          width: 340,
          padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceMd),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: dividerColor))),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr('Notifications'), style: TextStyle(fontSize: DevLinkTokens.fontBody, fontWeight: FontWeight.w700, color: textColor)),
              if (_unreadCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.space2xs),
                  decoration:
                      BoxDecoration(color: context.cs.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                  child: Text(trf('{n} new', {'n': _unreadCount}),
                      style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: context.cs.error)),
                ),
            ],
          ),
        ),
        if (_notifications.isEmpty)
          Container(
            width: 340,
            padding: const EdgeInsets.all(DevLinkTokens.space2xl),
            child: Column(
              children: [
                Icon(Icons.notifications_off_rounded, size: DevLinkTokens.iconXl, color: context.cs.onSurfaceVariant.withValues(alpha: 0.5)),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Text(tr('No notifications yet'), style: TextStyle(color: context.cs.onSurfaceVariant)),
              ],
            ),
          )
        else
          Container(
            width: 340,
            constraints: const BoxConstraints(maxHeight: 400),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _notifications.map((notif) {
                  return InkWell(
                    onTap: () async {
                      if (notif.type == 'engagement' && notif.referenceId != null) {
                        _menuController.close();
                        Navigator.push(context, MaterialPageRoute(builder: (_) => EngagementPage(engagementId: notif.referenceId!)));
                      }
                      if (!notif.isRead) {
                        await NotificationService.markAsRead(notif.id);
                        _loadNotifications();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceMd),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: dividerColor)),
                        color: notif.isRead ? Colors.transparent : _getIconColor(notif.type).withValues(alpha: 0.05),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                            decoration: BoxDecoration(color: _getIconColor(notif.type).withValues(alpha: 0.15), shape: BoxShape.circle),
                            child: Icon(_getIcon(notif.type), color: _getIconColor(notif.type), size: DevLinkTokens.iconSm),
                          ),
                          const SizedBox(width: DevLinkTokens.spaceMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(notif.title,
                                    style: TextStyle(
                                        fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.w700,
                                        color: textColor,
                                        fontSize: DevLinkTokens.fontCaption)),
                                const SizedBox(height: DevLinkTokens.spaceXs),
                                Text(notif.message, style: TextStyle(color: subTextColor, fontSize: DevLinkTokens.fontMicro, height: 1.4)),
                              ],
                            ),
                          ),
                          if (!notif.isRead)
                            Container(
                              margin: const EdgeInsetsDirectional.only(top: DevLinkTokens.spaceXs, start: DevLinkTokens.spaceSm),
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(color: context.cs.error, shape: BoxShape.circle),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
      builder: (context, controller, child) {
        return Stack(
          children: [
            IconButton(
              tooltip: _unreadCount > 0 ? trf('Notifications, {n} unread', {'n': _unreadCount}) : tr('Notifications'),
              onPressed: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  _loadNotifications();
                  _markAllAsRead(); // ✅ أول ما تفتح القائمة، بتتعلم كل الإشعارات كمقروءة
                  controller.open();
                }
              },
              icon: Icon(Icons.notifications_outlined, color: context.cs.onSurfaceVariant),
            ),
            if (_unreadCount > 0)
              PositionedDirectional(
                end: DevLinkTokens.spaceXs,
                top: DevLinkTokens.spaceXs,
                // A new notification makes the badge pop and its number roll.
                child: DLBump(
                  value: _unreadCount,
                  when: (before, now) => (now as int) > (before as int),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceXs),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: context.cs.error, borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull)),
                    child: DLAnimatedCount(
                        value: _unreadCount,
                        format: (n) => n > 99 ? '99+' : '$n',
                        style: TextStyle(color: context.cs.onError, fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

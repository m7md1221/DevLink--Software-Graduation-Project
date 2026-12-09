import '../../l10n/language.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/support_message_model.dart';
import '../../services/realtime_service.dart';
import '../../services/support_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';

class CustomerSupportMessagesPage extends StatefulWidget {
  final int userId;

  const CustomerSupportMessagesPage({super.key, required this.userId});

  @override
  State<CustomerSupportMessagesPage> createState() => _CustomerSupportMessagesPageState();
}

class _CustomerSupportMessagesPageState extends State<CustomerSupportMessagesPage> {
  List<SupportMessageModel> _messages = [];
  bool _isLoading = true;
  StreamSubscription<RealtimeEvent>? _live;

  @override
  void initState() {
    super.initState();
    _load();
    // An admin's reply appears live.
    _live = Realtime.instance.events
        .where((e) => e.type == RealtimeEvent.support || e.type == RealtimeEvent.reconnected)
        .listen((_) => _load(quiet: true));
    Realtime.instance.ensureStarted();
  }

  @override
  void dispose() {
    _live?.cancel();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _isLoading = true);
    final list = await SupportService.getMyMessages(widget.userId);
    if (!mounted) return;
    // The newest request opens expanded, so its reply counts as read like an opened one.
    if (list.isNotEmpty && (list.first.adminReply ?? '').isNotEmpty) SupportService.markReplyAsRead(list.first.id);
    setState(() {
      _messages = list;
      _isLoading = false;
    });
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'New':
        return context.cs.primary;
      case 'Read':
        return context.dl.warning;
      case 'Replied':
        return context.dl.success;
      default:
        return context.cs.outline;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'New':
        return 'Pending';
      case 'Read':
        return tr('In Review');
      case 'Replied':
        return 'Replied';
      default:
        return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Replied':
        return Icons.check_circle_rounded;
      case 'Read':
        return Icons.visibility_rounded;
      default:
        return Icons.pending_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: DevLinkTokens.elevationNone,
        leading: IconButton(
          tooltip: tr('Back'),
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
        ),
        title: Text(
          tr('My messages'),
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: DevLinkTokens.fontTitle,
          ),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: context.cs.primary),
            )
          : _messages.isEmpty
              ? _emptyState(textPrimary, textSecondary)
              : RefreshIndicator(
                  color: context.cs.primary,
                  onRefresh: _load,
                  child: DLGridBackdrop(
                      // A reading column on wide screens; the newest request opens with its reply showing.
                      child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) => _messageCard(
                          _messages[i],
                          isDark,
                          cardColor,
                          textPrimary,
                          textSecondary,
                          open: i == 0,
                        ),
                      ),
                    ),
                  )),
                ),
    );
  }

  Widget _emptyState(Color textPrimary, Color textSecondary) {
    return Center(
      child: DLEmptyState(
        icon: Icons.inbox_rounded,
        title: tr('No messages yet'),
        message: tr("You haven't contacted support yet"),
      ),
    );
  }

  Widget _messageCard(
    SupportMessageModel msg,
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary, {
    bool open = false,
  }) {
    final statusColor = _statusColor(msg.status);
    final borderColor = context.cs.outlineVariant;
    final hasReply = msg.adminReply != null && msg.adminReply!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: hasReply ? context.dl.success.withValues(alpha: 0.4) : borderColor,
          width: hasReply ? 1.8 : 1.2,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          initiallyExpanded: open,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: DevLinkTokens.spaceLg,
            vertical: DevLinkTokens.spaceXs,
          ),
          childrenPadding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg),
          onExpansionChanged: (expanded) {
            if (expanded && hasReply) {
              SupportService.markReplyAsRead(msg.id);
            }
          },
          leading: Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: Icon(
              _statusIcon(msg.status),
              color: statusColor,
              size: DevLinkTokens.iconMd,
            ),
          ),
          title: Text(
            msg.subject, textDirection: contentDirection(msg.subject),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: DevLinkTokens.fontLabel,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DevLinkTokens.spaceSm,
                    vertical: DevLinkTokens.spaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  ),
                  child: Text(
                    tr(_statusLabel(msg.status)),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceSm),
                if (hasReply)
                  Row(
                    children: [
                      Icon(
                        Icons.mark_email_read_rounded,
                        size: DevLinkTokens.iconSm,
                        color: context.dl.success,
                      ),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        tr('Has reply'),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          fontWeight: FontWeight.w700,
                          color: context.dl.success,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          iconColor: textSecondary,
          collapsedIconColor: textSecondary,
          children: [
            const SizedBox(height: DevLinkTokens.spaceXs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.person_rounded,
                        size: DevLinkTokens.iconSm,
                        color: textSecondary,
                      ),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        tr('Your message'),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          fontWeight: FontWeight.w700,
                          color: textSecondary,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    msg.message, textDirection: contentDirection(msg.message),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontCaption,
                      color: textPrimary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            if (hasReply) ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                decoration: BoxDecoration(
                  color: context.dl.success.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  border: Border.all(
                    color: context.dl.success.withValues(alpha: 0.3),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.support_agent_rounded,
                          size: DevLinkTokens.iconSm,
                          color: context.dl.success,
                        ),
                        const SizedBox(width: DevLinkTokens.spaceXs),
                        Text(
                          tr('Support team reply'),
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontMicro,
                            fontWeight: FontWeight.w700,
                            color: context.dl.success,
                            letterSpacing: 0,
                          ),
                        ),
                        const Spacer(),
                        if (msg.repliedAt != null)
                          Text(
                            msg.repliedAt!.toString().substring(5, 16),
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontMicro,
                              color: textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: DevLinkTokens.spaceSm),
                    Text(
                      msg.adminReply!,
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontCaption,
                        color: textPrimary,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                decoration: BoxDecoration(
                  color: context.dl.warning.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: DevLinkTokens.iconSm,
                      color: context.dl.warning,
                    ),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    Expanded(
                      child: Text(
                        tr('Waiting for support team response'),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          color: textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

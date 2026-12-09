import '../../l10n/language.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../../models/support_message_model.dart';
import '../../services/realtime_service.dart';
import '../../services/support_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';

class AdminSupportPage extends StatefulWidget {
  const AdminSupportPage({super.key});

  @override
  State<AdminSupportPage> createState() => _AdminSupportPageState();
}

class _AdminSupportPageState extends State<AdminSupportPage> {
  List<SupportMessageModel> _messages = [];
  List<SupportMessageModel> _filtered = [];
  bool _isLoading = true;
  String _filter = 'All';
  StreamSubscription<RealtimeEvent>? _live;

  @override
  void initState() {
    super.initState();
    _load();
    // New requests arrive live; after a reconnect, fetch what was missed.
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
    final list = await SupportService.getAllMessages();
    if (!mounted) return;
    setState(() {
      _messages = list;
      _isLoading = false;
      _applyFilter();
    });
  }

  void _applyFilter() {
    if (_filter == 'All') {
      _filtered = _messages;
    } else {
      _filtered = _messages.where((m) => m.status == _filter).toList();
    }
  }

  void _onFilterChanged(String f) {
    setState(() {
      _filter = f;
      _applyFilter();
    });
  }

  // ✅ دالة حذف الرسائل اللي تم الرد عليها
  Future<void> _deleteRepliedMessages() async {
    final replied = _messages.where((m) => m.isReplied).toList();

    if (replied.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('No replied messages to delete')),
          backgroundColor: context.dl.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        title: Text(tr('Delete Replied Messages?'), style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
          trf('Are you sure you want to delete all {n} replied messages? This cannot be undone.', {'n': replied.length}),
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel'), style: TextStyle(color: context.cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.cs.error,
              foregroundColor: context.cs.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
            ),
            child: Text(tr('Delete'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    for (final msg in replied) {
      await SupportService.deleteMessage(msg.id);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trf('{n} messages deleted', {'n': replied.length})),
          backgroundColor: context.dl.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _load();
    }
  }

  Future<void> _openMessage(SupportMessageModel msg) async {
    if (msg.isNew) {
      await SupportService.markAsRead(msg.id);
    }

    if (!mounted) return;

    final replied = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _SupportMessageDetailsPage(message: msg),
      ),
    );

    if (replied == true) _load();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'New':
        return context.cs.primary;
      case 'Read':
        return context.dl.warning;
      case 'Replied':
        return context.dl.success;
      case 'Closed':
        return context.cs.outline;
      default:
        return context.cs.outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth > 1100;
            final hPad = isDesktop ? 40.0 : 20.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  children: [
                    _buildAppBar(
                      isDark,
                      cardColor,
                      textPrimary,
                      textSecondary,
                      borderColor,
                      isDesktop: isDesktop,
                    ),
                    _buildFilterChips(
                      isDark,
                      cardColor,
                      textSecondary,
                      hPad: hPad,
                    ),
                    const SizedBox(height: DevLinkTokens.spaceSm),
                    Expanded(
                      child: _isLoading
                          ? Center(
                              child: CircularProgressIndicator(
                                color: context.cs.primary,
                              ),
                            )
                          : _filtered.isEmpty
                              ? _emptyState(textPrimary, textSecondary)
                              : RefreshIndicator(
                                  color: context.cs.primary,
                                  onRefresh: _load,
                                  child: DLGridBackdrop(
                                      child: ListView.builder(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                      hPad,
                                      DevLinkTokens.spaceSm,
                                      hPad,
                                      DevLinkTokens.space3xl,
                                    ),
                                    itemCount: _filtered.length,
                                    itemBuilder: (_, i) => _messageCard(
                                      _filtered[i],
                                      isDark,
                                      cardColor,
                                      textPrimary,
                                      textSecondary,
                                      borderColor,
                                    ),
                                  )),
                                ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAppBar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor, {
    required bool isDesktop,
  }) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceLg,
        isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg,
        isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceLg,
        isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceMd,
      ),
      child: Row(
        children: [
          Material(
            color: cardColor,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            elevation: isDark ? 0 : 2,
            child: Semantics(button: true, label: tr('Back'), child: InkWell(
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  border: Border.all(
                    color: borderColor,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: textPrimary,
                  size: DevLinkTokens.iconMd,
                ),
              ),
            )),
          ),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Support messages'),
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.space2xs),
                Text(
                  trf(_messages.length == 1 ? '{n} message' : '{n} messages', {'n': _messages.length}),
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // ✅ زر الحذف الثابت للرسائل المردود عليها
          Padding(
            padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceMd),
            child: Material(
              color: context.cs.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              child: InkWell(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                onTap: _deleteRepliedMessages,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceSm),
                  child: Row(
                    children: [
                      Icon(Icons.delete_sweep_rounded, color: context.cs.error, size: DevLinkTokens.iconMd),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        tr('Delete'),
                        style: TextStyle(
                          color: context.cs.error,
                          fontWeight: FontWeight.w700,
                          fontSize: DevLinkTokens.fontCaption,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (_messages.where((m) => m.isNew).isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DevLinkTokens.spaceMd,
                vertical: DevLinkTokens.spaceXs,
              ),
              decoration: BoxDecoration(
                color: context.cs.primary,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Text(
                trf('{n} new', {'n': _messages.where((m) => m.isNew).length}),
                style: TextStyle(
                  color: context.cs.onPrimary,
                  fontSize: DevLinkTokens.fontMicro,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(
    bool isDark,
    Color cardColor,
    Color textSecondary, {
    required double hPad,
  }) {
    final filters = ['All', 'New', 'Read', 'Replied'];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final selected = _filter == f;
            final color = f == 'All' ? context.cs.primary : _statusColor(f);

            return Padding(
              padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceSm),
              child: InkWell(
                onTap: () => _onFilterChanged(f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: DevLinkTokens.spaceLg,
                    vertical: DevLinkTokens.spaceSm,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? color : color.withValues(alpha: isDark ? 0.15 : 0.10),
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
                    border: Border.all(
                      color: selected ? color : color.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    tr(f),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      fontWeight: FontWeight.w700,
                      color: selected ? context.cs.onPrimary : color,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _messageCard(
    SupportMessageModel msg,
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    final statusColor = _statusColor(msg.status);

    return InkWell(
      onTap: () => _openMessage(msg),
      child: Container(
        margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(
            color: msg.isNew ? statusColor.withValues(alpha: 0.5) : borderColor,
            width: msg.isNew ? 1.8 : 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  ),
                  child: Icon(
                    msg.isReplied
                        ? Icons.check_circle_rounded
                        : msg.isNew
                            ? Icons.mark_email_unread_rounded
                            : Icons.email_rounded,
                    color: statusColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.subject, textDirection: contentDirection(msg.subject),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontBodySmall,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      // Name and email on separate lines, so a long list scans by sender.
                      Text(
                        msg.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          color: textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        ltr(msg.email),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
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
                    msg.status,
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Text(
                msg.message, textDirection: contentDirection(msg.message),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: DevLinkTokens.fontCaption,
                  color: textPrimary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(Color textPrimary, Color textSecondary) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
            decoration: BoxDecoration(
              color: context.cs.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inbox_rounded,
              size: DevLinkTokens.iconHero,
              color: context.cs.primary,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(
            tr('No messages'),
            style: TextStyle(
              fontSize: DevLinkTokens.fontTitle,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr('No support messages yet'),
            style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DETAILS PAGE (بدون تغيير)
// ============================================================
class _SupportMessageDetailsPage extends StatefulWidget {
  final SupportMessageModel message;

  const _SupportMessageDetailsPage({required this.message});

  @override
  State<_SupportMessageDetailsPage> createState() => _SupportMessageDetailsPageState();
}

class _SupportMessageDetailsPageState extends State<_SupportMessageDetailsPage> {
  final _replyController = TextEditingController();
  bool _isSending = false;
  bool _didReply = false;

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);

    final result = await SupportService.replyToMessage(
      messageId: widget.message.id,
      reply: text,
    );

    if (!mounted) return;
    setState(() => _isSending = false);

    if (result['success'] == true) {
      _didReply = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Reply sent successfully')),
          backgroundColor: context.dl.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() {});
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(result['message'] ?? 'Something went wrong. Try again.')),
          backgroundColor: context.cs.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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

  @override
  Widget build(BuildContext context) {
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;

    final msg = widget.message;
    final statusColor = _statusColor(msg.status);

    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _didReply);
        return false;
      },
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: cardColor,
          elevation: DevLinkTokens.elevationNone,
          leading: IconButton(
            tooltip: tr('Back'),
            onPressed: () => Navigator.pop(context, _didReply),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: textPrimary,
            ),
          ),
          title: Text(
            tr('Message details'),
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: DevLinkTokens.fontTitle,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(
                      color: borderColor,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                            ),
                            child: Icon(
                              Icons.person_rounded,
                              color: statusColor,
                              size: DevLinkTokens.iconMd,
                            ),
                          ),
                          const SizedBox(width: DevLinkTokens.spaceMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.name,
                                  style: TextStyle(
                                    fontSize: DevLinkTokens.fontBody,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: DevLinkTokens.space2xs),
                                Text(
                                  msg.email,
                                  style: TextStyle(
                                    fontSize: DevLinkTokens.fontMicro,
                                    color: textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
                              msg.status,
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontMicro,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (msg.userType != null) ...[
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DevLinkTokens.spaceSm,
                            vertical: DevLinkTokens.spaceXs,
                          ),
                          decoration: BoxDecoration(
                            color: context.cs.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          ),
                          child: Text(
                            msg.userType!,
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontMicro,
                              fontWeight: FontWeight.w700,
                              color: context.cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(
                      color: borderColor,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Subject'),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          color: textSecondary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXs),
                      Text(
                        msg.subject, textDirection: contentDirection(msg.subject),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontBody,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      Text(
                        tr('Message'),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          color: textSecondary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceSm),
                      Container(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                        decoration: BoxDecoration(
                          color: context.cs.surface,
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        width: double.infinity,
                        child: Text(
                          msg.message, textDirection: contentDirection(msg.message),
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontLabel,
                            color: textPrimary,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),
                if (msg.isReplied && msg.adminReply != null) ...[
                  Container(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      border: Border.all(
                        color: context.dl.success.withValues(alpha: 0.3),
                        width: 1.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: context.dl.success,
                              size: DevLinkTokens.iconSm,
                            ),
                            const SizedBox(width: DevLinkTokens.spaceSm),
                            Text(
                              tr('Your reply'),
                              style: TextStyle(
                                fontSize: DevLinkTokens.fontLabel,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: DevLinkTokens.spaceSm),
                        Container(
                          padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                          decoration: BoxDecoration(
                            color: context.dl.success.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          ),
                          width: double.infinity,
                          child: Text(
                            msg.adminReply!,
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontLabel,
                              color: textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ),
                        if (msg.repliedAt != null) ...[
                          const SizedBox(height: DevLinkTokens.spaceSm),
                          Text(
                            trf('Replied at: {when}', {'when': msg.repliedAt.toString().substring(0, 16)}),
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontMicro,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceLg),
                ],
                if (!msg.isReplied || _didReply)
                  Container(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      border: Border.all(
                        color: borderColor,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _didReply ? tr('Reply Sent') : tr('Write a Reply'),
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontLabel,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: DevLinkTokens.spaceMd),
                        TextField(
                          controller: _replyController,
                          maxLines: 5,
                          enabled: !_didReply,
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontLabel,
                            color: textPrimary,
                            height: 1.5,
                          ),
                          decoration: InputDecoration(
                            hintText: _didReply ? tr('Reply sent') : tr('Type your reply to this user...'),
                            hintStyle: TextStyle(
                              color: textSecondary,
                              fontSize: DevLinkTokens.fontCaption,
                            ),
                            filled: true,
                            fillColor: inputFill,
                            contentPadding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                              borderSide: BorderSide(
                                color: context.dl.success,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: DevLinkTokens.spaceMd),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: (_isSending || _didReply) ? null : _sendReply,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.dl.success,
                              foregroundColor: context.cs.onPrimary,
                              disabledBackgroundColor: _didReply ? context.dl.success.withValues(alpha: 0.5) : null,
                              elevation: DevLinkTokens.elevationNone,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                              ),
                            ),
                            child: _isSending
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: context.cs.onPrimary,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _didReply ? Icons.check_rounded : Icons.send_rounded,
                                        size: 20,
                                      ),
                                      const SizedBox(width: DevLinkTokens.spaceSm),
                                      Text(
                                        _didReply ? tr('Reply sent') : tr('Send reply'),
                                        style: const TextStyle(
                                          fontSize: DevLinkTokens.fontLabel,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

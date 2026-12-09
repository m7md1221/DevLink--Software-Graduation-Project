import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../services/media_url.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class PostApplicationsPage extends StatefulWidget {
  final int postId;
  final int requesterId;
  final String? postContent;

  const PostApplicationsPage({
    super.key,
    required this.postId,
    required this.requesterId,
    this.postContent,
  });

  @override
  State<PostApplicationsPage> createState() => _PostApplicationsPageState();
}

class _PostApplicationsPageState extends State<PostApplicationsPage> {
  List<PostApplicationModel> _applications = [];
  bool _isLoading = true;
  int? _acceptingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);

    final list = await PostService.getPostApplications(
      postId: widget.postId,
      requesterId: widget.requesterId,
    );

    if (!mounted) return;
    setState(() {
      _applications = list;
      _isLoading = false;
    });
  }

  Future<void> _accept(PostApplicationModel app) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? context.cs.surfaceContainerLowest : context.cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        title: Text(
          tr('Accept Application?'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          trf('Accept {name} for this post?\n\nThis will reject all other applications and close the post.', {'name': app.programmerName}),
          style: const TextStyle(fontSize: DevLinkTokens.fontLabel, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              tr('Cancel'),
              style: TextStyle(
                color: context.cs.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.dl.success,
              foregroundColor: context.cs.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
            ),
            child: Text(
              tr('Accept'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _acceptingId = app.id);

    final result = await PostService.acceptApplication(
      postId: widget.postId,
      applicationId: app.id,
      requesterId: widget.requesterId,
    );

    if (!mounted) return;
    setState(() => _acceptingId = null);

    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Application accepted!')),
          backgroundColor: context.dl.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _load();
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
          trf('Applications ({n})', {'n': _applications.length}),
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
          : _applications.isEmpty
              ? _emptyState(textPrimary, textSecondary)
              : RefreshIndicator(
                  color: context.cs.primary,
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                    itemCount: _applications.length,
                    itemBuilder: (_, i) => _applicationCard(
                      _applications[i],
                      isDark,
                      cardColor,
                      textPrimary,
                      textSecondary,
                    ),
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
              Icons.people_outline_rounded,
              size: DevLinkTokens.iconHero,
              color: context.cs.primary,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(
            tr('No applications yet'),
            style: TextStyle(
              fontSize: DevLinkTokens.fontTitle,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr('Programmers will apply soon'),
            style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _applicationCard(
    PostApplicationModel app,
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    final borderColor = context.cs.outlineVariant;

    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    switch (app.status) {
      case 'Accepted':
        statusColor = context.dl.success;
        statusIcon = Icons.check_circle_rounded;
        statusLabel = 'Accepted';
        break;
      case 'Rejected':
        statusColor = context.cs.error;
        statusIcon = Icons.cancel_rounded;
        statusLabel = 'Rejected';
        break;
      default:
        statusColor = context.dl.warning;
        statusIcon = Icons.pending_rounded;
        statusLabel = 'Pending';
    }

    final isAccepting = _acceptingId == app.id;

    return Container(
      margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: app.status == 'Pending' ? borderColor : statusColor.withValues(alpha: 0.4),
          width: app.status == 'Pending' ? 1.2 : 1.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.cs.primary.withValues(alpha: 0.12),
                  border: Border.all(
                    color: context.cs.primary,
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: app.programmerHasImage
                      ? Image.network(
                          MediaUrl.resolve(app.programmerAvatarUrl),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.code_rounded,
                            color: context.cs.primary,
                            size: DevLinkTokens.iconLg,
                          ),
                        )
                      : Icon(
                          Icons.code_rounded,
                          color: context.cs.primary,
                          size: DevLinkTokens.iconLg,
                        ),
                ),
              ),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            app.programmerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontBodySmall,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        if (app.programmerIsVerified)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: DevLinkTokens.spaceXs),
                            child: Icon(
                              Icons.verified_rounded,
                              size: DevLinkTokens.iconSm,
                              color: context.dl.success,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: DevLinkTokens.spaceXs),
                    if (app.programmerSpecialty != null)
                      Text(
                        app.programmerSpecialty!,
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
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: DevLinkTokens.iconSm, color: statusColor),
                    const SizedBox(width: DevLinkTokens.spaceXs),
                    Text(
                      tr(statusLabel),
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontMicro,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
            decoration: BoxDecoration(
              color: context.cs.surface,
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: Text(
              app.proposal, textDirection: contentDirection(app.proposal),
              style: TextStyle(
                fontSize: DevLinkTokens.fontCaption,
                color: textPrimary,
                height: 1.5,
              ),
            ),
          ),
          if (app.price != null || app.duration != null) ...[
            const SizedBox(height: DevLinkTokens.spaceSm),
            Row(
              children: [
                if (app.price != null) ...[
                  _infoChip(
                    icon: Icons.attach_money_rounded,
                    label: '${app.price}',
                    color: context.dl.success,
                  ),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                ],
                if (app.duration != null)
                  _infoChip(
                    icon: Icons.schedule_rounded,
                    label: app.duration!,
                    color: context.dl.warning,
                  ),
              ],
            ),
          ],
          if (app.status == 'Pending') ...[
            const SizedBox(height: DevLinkTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isAccepting ? null : () => _accept(app),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.dl.success,
                  foregroundColor: context.cs.onPrimary,
                  elevation: DevLinkTokens.elevationNone,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  ),
                ),
                child: isAccepting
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
                          const Icon(Icons.check_rounded, size: DevLinkTokens.iconMd),
                          const SizedBox(width: DevLinkTokens.spaceSm),
                          Text(
                            tr('Accept this programmer'),
                            style: const TextStyle(
                              fontSize: DevLinkTokens.fontCaption,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: DevLinkTokens.iconSm, color: color),
          const SizedBox(width: DevLinkTokens.spaceXs),
          Text(
            label,
            style: TextStyle(
              fontSize: DevLinkTokens.fontMicro,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../../models/post_model.dart';
import '../../../services/post_service.dart';
import '../../../services/media_url.dart';
import '../../../widgets/custom_toast.dart';
import '../../../theme/devlink_tokens.dart';
import '../../../widgets/dl/dl_widgets.dart';
import '../../Common/project_details_page.dart';
import '../compare_applicants_page.dart';
import 'comments_sheet.dart';
import '../apply_to_post_page.dart';
import '../post_applications_page.dart';
import '../../../theme/dl_context.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final int currentUserId;
  final String currentUserType;
  final VoidCallback onChanged;
  final VoidCallback? onOpenProfile;

  const PostCard({
    super.key,
    required this.post,
    required this.currentUserId,
    this.currentUserType = 'Customer',
    required this.onChanged,
    this.onOpenProfile,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard>
    with SingleTickerProviderStateMixin {
  late bool _isLiked;
  late int _likeCount;
  late int _commentCount;
  late int _applicationsCount;
  late bool _isClosed;
  late bool _isSaved;
  bool _isLiking = false;
  bool _hasApplied = false;
  bool _checkingApplied = true;

  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.post.isLikedByMe;
    _likeCount = widget.post.likeCount;
    _commentCount = widget.post.commentCount;
    _applicationsCount = widget.post.applicationsCount;
    _isClosed = widget.post.isClosed;
    _isSaved = widget.post.isSaved;
    _checkApplied();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkApplied() async {
    if (widget.currentUserType != 'Programmer') {
      setState(() => _checkingApplied = false);
      return;
    }
    final applied = await PostService.hasUserApplied(
      postId: widget.post.id,
      userId: widget.currentUserId,
    );
    if (!mounted) return;
    setState(() {
      _hasApplied = applied;
      _checkingApplied = false;
    });
  }

  Future<void> _toggleLike() async {
    if (_isLiking) return;
    setState(() => _isLiking = true);

    if (!_isLiked) _controller.forward().then((_) => _controller.reverse());

    final result = await PostService.toggleLike(
      postId: widget.post.id,
      userId: widget.currentUserId,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _isLiked = result['isLiked'] == true;
        _likeCount = result['likeCount'] ?? _likeCount;
      });
    }
    setState(() => _isLiking = false);
  }

  Future<void> _toggleSave() async {
    final result = await PostService.toggleSavePost(
      postId: widget.post.id,
      userId: widget.currentUserId,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() => _isSaved = result['isSaved'] == true);
      CustomToast.show(
        context,
        _isSaved ? 'Post saved' : 'Post unsaved',
      );
    } else {
      CustomToast.show(
        context,
        result['message'] ?? 'Failed',
        isError: true,
      );
    }
  }

  Future<void> _openComments() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentsSheet(
        postId: widget.post.id,
        currentUserId: widget.currentUserId,
      ),
    );
    if (added == true) setState(() => _commentCount++);
  }

  Future<void> _openApply() async {
    // Projects take the structured form, which starts from the project page.
    if (widget.post.isProject) return _openProject();
    final applied = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ApplyToPostPage(
          postId: widget.post.id,
          programmerId: widget.currentUserId,
          postAuthorName: widget.post.authorName,
          postContent: widget.post.content,
          requiredFramework: widget.post.framework,
        ),
      ),
    );
    if (applied == true) {
      setState(() {
        _hasApplied = true;
        _applicationsCount++;
      });
    }
  }

  Future<void> _openApplications() async {
    if (widget.post.isProject) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CompareApplicantsPage(
            projectId: widget.post.id,
            projectTitle: widget.post.title ?? '',
            currentUserId: widget.currentUserId,
            projectClosed: _isClosed,
          ),
        ),
      );
      if (mounted) widget.onChanged();
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostApplicationsPage(
          postId: widget.post.id,
          requesterId: widget.currentUserId,
          postContent: widget.post.content,
        ),
      ),
    );
    if (mounted) widget.onChanged();
  }

  Future<void> _confirmDelete() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary =
        context.cs.onSurface;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        title: Text(
          'Delete Post?',
          style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary),
        ),
        content: Text(
          'This post will be permanently removed from your feed.',
          style: TextStyle(color: textPrimary, fontSize: DevLinkTokens.fontLabel),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(
                    color: context.cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.cs.error,
              foregroundColor: context.cs.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
            ),
            child: const Text('Delete',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await PostService.deletePost(
      postId: widget.post.id,
      userId: widget.currentUserId,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      CustomToast.show(context, 'Post deleted successfully');
      widget.onChanged();
    } else {
      CustomToast.show(context, result['message'] ?? 'Failed to delete post',
          isError: true);
    }
  }

  String _formatDateTime(DateTime date) {
    final local = date.isUtc ? date.toLocal() : date;
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    int hour = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final ampm = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    return '$day/$month/$year  $hour:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary =
        context.cs.onSurface;
    final textSecondary =
        context.cs.onSurfaceVariant;
    final borderColor =
        context.cs.outlineVariant;

    final isProgrammer = widget.currentUserType == 'Programmer';
    // KI-56 (owner decision UI-11): only customers' posts take applications; the API
    // refuses an application to a programmer's post (D-11), so don't offer one.
    final ownerTakesApplications = widget.post.authorType != 'Programmer';
    final canApply = isProgrammer &&
        ownerTakesApplications &&
        !widget.post.isMine &&
        !_isClosed &&
        !_hasApplied;
    final canViewApplications = widget.post.isMine;

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                isMobile ? DevLinkTokens.spaceSm : DevLinkTokens.spaceMd,
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: widget.onOpenProfile,
                    child: _Avatar(
                      userId: widget.post.userId,
                      url: widget.post.authorImage,
                      hasImage: widget.post.authorImage != null,
                      authorType: widget.post.authorType,
                      size: isMobile ? 40 : 46,
                    ),
                  ),
                  const SizedBox(width: DevLinkTokens.spaceMd),
                  Expanded(
                    child: InkWell(
                      onTap: widget.onOpenProfile,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.post.authorName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isMobile ? DevLinkTokens.fontLabel : DevLinkTokens.fontBodySmall,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                              // KI-60 (owner decision UI-12): no verified badge on post cards. It was
                              // shown for every programmer; the feed has no verification field yet.
                            ],
                          ),
                          const SizedBox(height: DevLinkTokens.spaceXs),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded,
                                  size: isMobile ? DevLinkTokens.iconSm : DevLinkTokens.iconSm,
                                  color: textSecondary),
                              const SizedBox(width: DevLinkTokens.spaceXs),
                              Text(
                                _formatDateTime(widget.post.createdAt),
                                style: TextStyle(
                                  fontSize: isMobile ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
                                  color: textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_isClosed)
                    const DLStatusChip(label: 'Assigned', icon: Icons.check_rounded, kind: DLChipKind.success),
                  if (widget.post.isMine && !_isClosed)
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_horiz_rounded,
                          color: textSecondary),
                      color: cardColor,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                      onSelected: (v) {
                        if (v == 'delete') _confirmDelete();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline_rounded,
                                  size: DevLinkTokens.iconSm, color: context.cs.error),
                              SizedBox(width: DevLinkTokens.spaceSm),
                              Text('Delete',
                                  style: TextStyle(
                                      color: context.cs.error,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            if (widget.post.isProject)
              _buildProject(isMobile)
            else if (widget.post.content != null &&
                widget.post.content!.trim().isNotEmpty)
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                  0,
                  isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                  isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceMd,
                ),
                child: Text(
                  widget.post.content!,
                  style: TextStyle(
                    fontSize: isMobile ? DevLinkTokens.fontCaption : DevLinkTokens.fontLabel,
                    color: textPrimary,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            // Framework badge
            if (widget.post.framework != null &&
                widget.post.framework!.isNotEmpty)
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                  0,
                  isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                  DevLinkTokens.spaceSm,
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                  decoration: BoxDecoration(
                    color: context.cs.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.code_rounded,
                          size: DevLinkTokens.iconSm, color: context.cs.primary),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        'Required: ${widget.post.framework}',
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          fontWeight: FontWeight.w700,
                          color: context.cs.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (widget.post.images.isNotEmpty) _buildImages(isDark, isMobile),

            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                isMobile ? DevLinkTokens.spaceSm : DevLinkTokens.spaceMd,
                isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg,
                isMobile ? DevLinkTokens.spaceXs : DevLinkTokens.spaceXs,
              ),
              child: Row(
                children: [
                  if (_likeCount > 0) ...[
                    Container(
                      padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
                      decoration: BoxDecoration(
                          color: context.cs.error, shape: BoxShape.circle),
                      child: Icon(Icons.favorite_rounded,
                          size: isMobile ? DevLinkTokens.iconSm : DevLinkTokens.iconSm, color: context.cs.onPrimary),
                    ),
                    const SizedBox(width: DevLinkTokens.spaceXs),
                    Text('$_likeCount',
                        style: TextStyle(
                            fontSize: isMobile ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
                            color: textSecondary,
                            fontWeight: FontWeight.w700)),
                  ],
                  const Spacer(),
                  InkWell(
                    onTap: canViewApplications ? _openApplications : null,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? DevLinkTokens.spaceSm : DevLinkTokens.spaceSm,
                          vertical: isMobile ? DevLinkTokens.spaceXs : DevLinkTokens.spaceXs),
                      decoration: BoxDecoration(
                        color: context.cs.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_alt_rounded,
                              size: isMobile ? DevLinkTokens.iconSm : DevLinkTokens.iconSm,
                              color: context.cs.primary),
                          const SizedBox(width: DevLinkTokens.spaceXs),
                          Text('$_applicationsCount',
                              style: TextStyle(
                                  fontSize: isMobile ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
                                  color: context.cs.primary,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  if (_commentCount > 0) ...[
                    SizedBox(width: isMobile ? DevLinkTokens.spaceSm : DevLinkTokens.spaceMd),
                    Icon(Icons.chat_bubble_outline_rounded,
                        size: isMobile ? DevLinkTokens.iconSm : DevLinkTokens.iconSm, color: textSecondary),
                    const SizedBox(width: DevLinkTokens.spaceXs),
                    Text('$_commentCount',
                        style: TextStyle(
                            fontSize: isMobile ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
                            color: textSecondary,
                            fontWeight: FontWeight.w700)),
                  ],
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
              child: Divider(
                  height: isMobile ? 12 : 16,
                  thickness: 1,
                  color: borderColor.withOpacity(0.5)),
            ),

            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? DevLinkTokens.spaceXs : DevLinkTokens.spaceXs, vertical: DevLinkTokens.spaceXs),
              child: Row(
                children: [
                  // Like
                  Expanded(
                    child: _actionButton(
                      icon: _isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      label: 'Like',
                      color:
                          _isLiked ? context.cs.error : textSecondary,
                      onTap: _toggleLike,
                      scaleAnimation: _scaleAnimation,
                      isMobile: isMobile,
                    ),
                  ),

                  // Comment (Customer only)
                  if (!isProgrammer)
                    Expanded(
                      child: _actionButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Comment',
                        color: textSecondary,
                        onTap: _openComments,
                        isMobile: isMobile,
                      ),
                    ),

                  // Save
                  Expanded(
                    child: _actionButton(
                      icon: _isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      label: _isSaved ? 'Saved' : 'Save',
                      color:
                          _isSaved ? context.dl.warning : textSecondary,
                      onTap: _toggleSave,
                      isMobile: isMobile,
                    ),
                  ),

                  // Apply / Applied / View
                  if (canApply)
                    Expanded(
                      child: _actionButton(
                        icon: Icons.send_rounded,
                        label: 'Apply',
                        color: context.cs.primary,
                        onTap: _checkingApplied ? null : _openApply,
                        isMobile: isMobile,
                      ),
                    )
                  else if (_hasApplied && !widget.post.isMine)
                    Expanded(
                      child: _actionButton(
                        icon: Icons.check_circle_rounded,
                        label: 'Applied',
                        color: context.dl.success,
                        onTap: null,
                        isMobile: isMobile,
                      ),
                    )
                  else if (canViewApplications)
                    Expanded(
                      child: _actionButton(
                        icon: Icons.people_alt_rounded,
                        label: 'View',
                        color: context.cs.primary,
                        onTap: _openApplications,
                        isMobile: isMobile,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openProject() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProjectDetailsPage(
          projectId: widget.post.id,
          currentUserId: widget.currentUserId,
          currentUserType: widget.currentUserType,
        ),
      ),
    );
    if (mounted) widget.onChanged();
  }

  Widget _buildProject(bool isMobile) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final post = widget.post;
    final meta = [
      requirementsLabel(post.criteriaCount),
      if (post.budgetMin != null || post.budgetMax != null) formatBudget(post.budgetMin, post.budgetMax),
      if (post.deadlineDays != null) formatDeadline(post.deadlineDays),
    ].join(' · ');

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg, 0, isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceLg, isMobile ? DevLinkTokens.spaceMd : DevLinkTokens.spaceMd),
      child: Semantics(
        button: true,
        label: 'Open project ${post.title}',
        child: InkWell(
          onTap: _openProject,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(post.title ?? '', style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface)),
                if ((post.content ?? '').isNotEmpty) ...[
                  const SizedBox(height: DevLinkTokens.spaceXs),
                  Text(post.content!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
                const SizedBox(height: DevLinkTokens.spaceMd),
                Row(
                  children: [
                    Expanded(
                      child: Text(meta,
                          style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onSurface, fontFeatures: const [FontFeature.tabularFigures()])),
                    ),
                    Text('View project', style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary)),
                    Icon(Icons.chevron_right_rounded, color: scheme.primary, size: DevLinkTokens.iconMd),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImages(bool isDark, bool isMobile) {
    final imgs = widget.post.images;

    if (imgs.length == 1) {
      return AspectRatio(
        aspectRatio: isMobile ? 4 / 3 : 16 / 9,
        child: _image(imgs[0].url, isDark),
      );
    }

    if (imgs.length == 2) {
      return SizedBox(
        height: isMobile ? 180 : 220,
        child: Row(
          children: [
            Expanded(child: _image(imgs[0].url, isDark)),
            const SizedBox(width: DevLinkTokens.space2xs),
            Expanded(child: _image(imgs[1].url, isDark)),
          ],
        ),
      );
    }

    return SizedBox(
      height: isMobile ? 220 : 260,
      child: Row(
        children: [
          Expanded(child: _image(imgs[0].url, isDark)),
          const SizedBox(width: DevLinkTokens.space2xs),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _image(imgs[1].url, isDark),
                if (imgs.length > 2)
                  Container(
                    color: context.cs.shadow.withOpacity(0.6),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_rounded,
                            color: context.cs.onPrimary, size: isMobile ? DevLinkTokens.iconLg : DevLinkTokens.iconXl),
                        const SizedBox(height: DevLinkTokens.spaceXs),
                        Text(
                          '+${imgs.length - 1}',
                          style: TextStyle(
                              color: context.cs.onPrimary,
                              fontSize: isMobile ? DevLinkTokens.fontTitleLarge : DevLinkTokens.fontTitleLarge,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _image(String url, bool isDark) {
    return Image.network(
      MediaUrl.resolve(url),
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return Container(
          color:
              context.cs.surface,
          child:
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      },
      errorBuilder: (_, __, ___) => Container(
        color: context.cs.surface,
        child: Center(
            child: Icon(Icons.broken_image_outlined,
                color: context.cs.onSurfaceVariant)),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
    Animation<double>? scaleAnimation,
    required bool isMobile,
  }) {
    Widget iconWidget =
        Icon(icon, size: isMobile ? DevLinkTokens.iconSm : DevLinkTokens.iconMd, color: color);
    if (scaleAnimation != null) {
      iconWidget =
          ScaleTransition(scale: scaleAnimation, child: iconWidget);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        onTap: onTap,
        splashColor: color.withOpacity(0.1),
        highlightColor: color.withOpacity(0.05),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: isMobile ? DevLinkTokens.spaceSm : DevLinkTokens.spaceMd),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconWidget,
              SizedBox(width: isMobile ? DevLinkTokens.spaceXs : DevLinkTokens.spaceSm),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: isMobile ? DevLinkTokens.fontMicro : DevLinkTokens.fontCaption,
                      fontWeight: FontWeight.w700,
                      color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final int userId;
  final String? url;
  final bool hasImage;
  final String authorType;
  final double size;

  const _Avatar({
    required this.userId,
    this.url,
    required this.hasImage,
    required this.authorType,
    this.size = 46,
  });

  @override
  Widget build(BuildContext context) {
    final color = authorType == 'Programmer'
        ? context.cs.primary
        : context.dl.success;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.12),
        border: Border.all(color: color, width: 2),
        
      ),
      child: ClipOval(
        child: hasImage
            ? Image.network(
                MediaUrl.resolve(url),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                    authorType == 'Programmer'
                        ? Icons.code_rounded
                        : Icons.person_rounded,
                    color: color,
                    size: size * 0.5),
              )
            : Icon(
                authorType == 'Programmer'
                    ? Icons.code_rounded
                    : Icons.person_rounded,
                color: color,
                size: size * 0.5),
      ),
    );
  }
}
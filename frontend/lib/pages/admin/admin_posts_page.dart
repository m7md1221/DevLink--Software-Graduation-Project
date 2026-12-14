import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';
import '../../services/media_url.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../theme/dl_context.dart';
import '../../widgets/dl/dl_brand.dart';

/// Title, brief and numbered criteria of a customer project, so the admin reviews what programmers will see.
class _ProjectReview extends StatelessWidget {
  final PostModel post;

  const _ProjectReview(this.post);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget block(String label, String? text) => (text == null || text.trim().isEmpty)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: DevLinkTokens.spaceXs),
                Text(text, textDirection: contentDirection(text), style: theme.textTheme.bodyLarge),
              ],
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(post.title ?? '', textDirection: contentDirection(post.title ?? ''), style: theme.textTheme.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(
          '${requirementsLabel(post.criteriaCount)} · ${formatBudget(post.budgetMin, post.budgetMax)} · ${formatDeadline(post.deadlineDays)}',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: DevLinkTokens.spaceMd),
        block(tr('The problem'), post.problemStatement),
        block(tr('Who will use it'), post.targetUsers),
        Text(tr('Acceptance criteria'), style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceSm),
        DLCriteriaList(criteria: post.criteria.map((c) => c.text).toList()),
      ],
    );
  }
}

class AdminPostsPage extends StatefulWidget {
  const AdminPostsPage({super.key});

  @override
  State<AdminPostsPage> createState() => _AdminPostsPageState();
}

class _AdminPostsPageState extends State<AdminPostsPage> with TickerProviderStateMixin {
  List<PostModel> _pendingPosts = [];
  bool _isLoading = true;

  int _totalPending = 0;
  int _totalImages = 0;

  late AnimationController _entranceController;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = CurvedAnimation(parent: _entranceController, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic));

    _entranceController.forward();
    _load();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await PostService.getPendingPosts();
    if (!mounted) return;
    setState(() {
      _pendingPosts = list;
      _totalPending = list.length;
      _totalImages = list.fold(0, (sum, post) => sum + post.images.length);
      _isLoading = false;
    });
  }

  Future<void> _approve(PostModel post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        title: Text(tr('Approve Post?'), style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(trf('Approve this post by {name}?', {'name': post.authorName}), style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel'), style: TextStyle(color: context.cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.dl.success,
              foregroundColor: context.cs.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
            ),
            child: Text(tr('Approve'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await PostService.approvePost(post.id);
    if (!mounted) return;

    if (result['success'] == true) {
      _showSnack(tr('✅ Post approved'), context.dl.success);
      _load();
    } else {
      _showSnack(result['message'] ?? tr('Something went wrong. Try again.'), context.cs.error);
    }
  }

  Future<void> _reject(PostModel post) async {
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        title: Text(tr('Reject post'), style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(trf('Reject post by {name}?', {'name': post.authorName}), style: const TextStyle(height: 1.5)),
            const SizedBox(height: DevLinkTokens.spaceSm),
            Text(tr('Leave a note explaining the reason. The user will receive it via email.'),
                style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: context.cs.onSurfaceVariant)),
            const SizedBox(height: DevLinkTokens.spaceLg),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: tr('Leave a note *'),
                hintText: tr('e.g. Please remove inappropriate content...'),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                contentPadding: const EdgeInsets.all(DevLinkTokens.spaceMd),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel'), style: TextStyle(color: context.cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () {
              if (noteController.text.trim().isEmpty) {
                _showSnack(tr('Please write a note'), context.dl.warning);
                return;
              }
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: context.cs.error,
              foregroundColor: context.cs.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
            ),
            child: Text(tr('Reject'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await PostService.rejectPost(
      postId: post.id,
      reason: noteController.text.trim(),
    );

    if (!mounted) return;

    if (result['success'] == true) {
      _showSnack(tr('❌ Post rejected'), context.cs.error);
      _load();
    } else {
      _showSnack(result['message'] ?? tr('Something went wrong. Try again.'), context.cs.error);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        margin: const EdgeInsets.all(DevLinkTokens.spaceLg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.of(context).size.width > 900;

    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: DevLinkTokens.elevationNone,
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
          child: Material(
            color: context.cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            child: Semantics(button: true, label: tr('Back'), child: InkWell(
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              onTap: () => Navigator.pop(context),
              child: Icon(
                Icons.arrow_back_rounded,
                color: textPrimary,
                size: DevLinkTokens.iconMd,
              ),
            )),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
              decoration: BoxDecoration(
                color: context.dl.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Icon(Icons.article_rounded, color: context.dl.warning, size: DevLinkTokens.iconSm),
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Text(
              tr('Posts management'),
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontTitle),
            ),
          ],
        ),
        actions: const [],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: _isLoading
                  ? const DLSkeletonPage()
                  : Column(
                      children: [
                        _buildGuidelinesCard(isDark, cardColor, textPrimary, textSecondary),
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                              DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  tr('Pending Posts'),
                                  '$_totalPending',
                                  Icons.pending_actions_rounded,
                                  context.dl.warning,
                                  cardColor,
                                  textPrimary,
                                  textSecondary,
                                  borderColor,
                                ),
                              ),
                              const SizedBox(width: DevLinkTokens.spaceMd),
                              Expanded(
                                child: _buildStatCard(
                                  tr('Total Images'),
                                  '$_totalImages',
                                  Icons.image_rounded,
                                  context.cs.primary,
                                  cardColor,
                                  textPrimary,
                                  textSecondary,
                                  borderColor,
                                ),
                              ),
                              if (isDesktop) ...[
                                const SizedBox(width: DevLinkTokens.spaceMd),
                                Expanded(
                                  child: _buildStatCard(
                                    tr('Status'),
                                    tr('Needs Review'),
                                    Icons.info_outline_rounded,
                                    context.cs.error,
                                    cardColor,
                                    textPrimary,
                                    textSecondary,
                                    borderColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Expanded(
                          child: _pendingPosts.isEmpty
                              ? _buildEmptyState(textPrimary, textSecondary)
                              : RefreshIndicator(
                                  color: context.dl.warning,
                                  onRefresh: _load,
                                  child: DLGridBackdrop(
                                      child: ListView.builder(
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, 0, DevLinkTokens.spaceLg, DevLinkTokens.space2xl),
                                    itemCount: _pendingPosts.length,
                                    itemBuilder: (_, i) => _buildPostCard(
                                      _pendingPosts[i],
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
          ),
        ),
      ),
    );
  }

  Widget _buildGuidelinesCard(bool isDark, Color cardColor, Color textPrimary, Color textSecondary) {
    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm),
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: context.cs.primary.withValues(alpha: isDark ? 0.10 : 0.05),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: context.cs.primary.withValues(alpha: 0.3), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
            decoration: BoxDecoration(
              color: context.cs.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.info_outline_rounded, color: context.cs.primary, size: DevLinkTokens.iconMd),
          ),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Review guidelines'),
                  style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: textPrimary),
                ),
                const SizedBox(height: DevLinkTokens.spaceXs),
                Text(
                  tr('Before approving a post, please ensure it does not contain any political or offensive language. The idea of the project must align with ethical and community standards.'),
                  style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color, Color cardColor, Color textPrimary, Color textSecondary, Color borderColor) {
    return _HoverCard(
      child: Container(
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
              child: Icon(icon, color: color, size: DevLinkTokens.iconMd),
            ),
            const SizedBox(height: DevLinkTokens.spaceMd),
            Text(value, style: TextStyle(fontSize: DevLinkTokens.fontTitleLarge, fontWeight: FontWeight.w700, color: textPrimary)),
            Text(tr(title), style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w600, color: textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color textPrimary, Color textSecondary) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
            decoration: BoxDecoration(color: context.dl.success.withValues(alpha: 0.10), shape: BoxShape.circle),
            child: Icon(Icons.check_circle_rounded, size: DevLinkTokens.iconHero, color: context.dl.success),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Text(tr('All Caught Up!'), style: TextStyle(fontSize: DevLinkTokens.fontTitle, fontWeight: FontWeight.w700, color: textPrimary)),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(tr('No pending posts to review'), style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary)),
        ],
      ),
    );
  }

  Widget _buildPostCard(PostModel post, bool isDark, Color cardColor, Color textPrimary, Color textSecondary, Color borderColor) {
    return _HoverCard(
      child: Container(
        margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceLg),
        padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(color: context.dl.warning.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (post.authorType == 'Programmer' ? context.cs.primary : context.dl.success).withValues(alpha: 0.12),
                    border: Border.all(color: post.authorType == 'Programmer' ? context.cs.primary : context.dl.success, width: 2),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      MediaUrl.resolve(post.authorImage),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        post.authorType == 'Programmer' ? Icons.code_rounded : Icons.person_rounded,
                        color: post.authorType == 'Programmer' ? context.cs.primary : context.dl.success,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(post.authorName, style: TextStyle(fontSize: DevLinkTokens.fontBodySmall, fontWeight: FontWeight.w700, color: textPrimary)),
                      Text(tr(post.authorType),
                          style: TextStyle(
                              fontSize: DevLinkTokens.fontMicro,
                              fontWeight: FontWeight.w700,
                              color: post.authorType == 'Programmer' ? context.cs.primary : context.dl.success)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                  decoration:
                      BoxDecoration(color: context.dl.warning.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                  child: Text(tr('PENDING'), style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: context.dl.warning)),
                ),
              ],
            ),
            const SizedBox(height: DevLinkTokens.spaceLg),
            if (post.isProject)
              _ProjectReview(post)
            else if (post.content != null && post.content!.trim().isNotEmpty)
              Text(post.content!, textDirection: contentDirection(post.content!), style: TextStyle(fontSize: DevLinkTokens.fontLabel, color: textPrimary, height: 1.5)),
            if (post.images.isNotEmpty) ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              SizedBox(
                height: 180,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: post.images.length,
                  itemBuilder: (_, i) => Container(
                    margin: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceSm),
                    width: 180,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      color: context.cs.surface,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      child: Image.network(
                        MediaUrl.resolve(post.images[i].url),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(child: Icon(Icons.broken_image, color: context.cs.onSurfaceVariant)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: DevLinkTokens.spaceLg),
            Divider(color: borderColor, height: 1),
            const SizedBox(height: DevLinkTokens.spaceLg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _reject(post),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.cs.error,
                      side: BorderSide(color: context.cs.error, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                    ),
                    icon: const Icon(Icons.close_rounded, size: DevLinkTokens.iconSm),
                    label: Text(tr('Reject'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontCaption)),
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceMd),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _approve(post),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.dl.success,
                      foregroundColor: context.cs.onPrimary,
                      elevation: DevLinkTokens.elevationNone,
                      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                    ),
                    icon: const Icon(Icons.check_rounded, size: DevLinkTokens.iconSm),
                    label: Text(tr('Approve'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontCaption)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HoverCard extends StatefulWidget {
  final Widget child;
  const _HoverCard({required this.child});

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

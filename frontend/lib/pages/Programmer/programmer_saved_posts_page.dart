import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../widgets/motion/dl_motion.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../Customer/widgets/post_card.dart';
import '../Customer/user_profile_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';

class ProgrammerSavedPostsPage extends StatefulWidget {
  final int userId;
  final String authorType;

  const ProgrammerSavedPostsPage({
    super.key,
    required this.userId,
    this.authorType = 'Programmer',
  });

  @override
  State<ProgrammerSavedPostsPage> createState() => _ProgrammerSavedPostsPageState();
}

class _ProgrammerSavedPostsPageState extends State<ProgrammerSavedPostsPage> {
  List<PostModel> _savedPosts = [];
  bool _isLoading = true;

  Color get primary => context.cs.primary;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await PostService.getSavedPosts(widget.userId);
    if (!mounted) return;
    setState(() {
      _savedPosts = list;
      _isLoading = false;
    });
  }

  void _openProfile(int userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfilePage(
          userId: userId,
          currentUserId: widget.userId,
          authorName: 'User',
          authorType: widget.authorType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.cs.surface;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;

    return Container(
      color: bgColor,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                        decoration: BoxDecoration(
                          color: context.dl.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        child: Icon(Icons.bookmark_rounded, color: context.dl.warning, size: DevLinkTokens.iconMd),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Saved projects'),
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontTitleLarge,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                              letterSpacing: 0,
                            ),
                          ),
                          Text(
                            _savedPosts.length == 1 ? tr('1 saved item') : trf('{n} saved items', {'n': _savedPosts.length}),
                            style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const DLSkeletonPage()
                      : _savedPosts.isEmpty
                          ? _empty(textPrimary, textSecondary)
                          : RefreshIndicator(
                              color: primary,
                              onRefresh: _load,
                              // Built when the posts arrive, so the first cards arrive with a short stagger.
                              child: DLGridBackdrop(
                                  child: DLEntranceScope(child: ListView.builder(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                    DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.space2xl),
                                itemCount: _savedPosts.length,
                                itemBuilder: (context, i) => dlListItem(context, i, PostCard(
                                  post: _savedPosts[i],
                                  currentUserId: widget.userId,
                                  currentUserType: 'Programmer',
                                  onChanged: _load,
                                  onOpenProfile: () => _openProfile(_savedPosts[i].userId),
                                )),
                              ))),
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(Color textPrimary, Color textSecondary) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
        child: DLEmptyState(
          icon: Icons.bookmark_border_rounded,
          title: tr('No saved posts'),
          message: tr('Tap the bookmark icon on any post to save it here'),
        ),
      ),
    );
  }
}

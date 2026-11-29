import 'package:flutter/material.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../Customer/widgets/post_card.dart';
import '../Customer/user_profile_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ProgrammerSavedPostsPage extends StatefulWidget {
  final int userId;
  final String authorType;

  const ProgrammerSavedPostsPage({
    super.key,
    required this.userId,
    this.authorType = 'Programmer',
  });

  @override
  State<ProgrammerSavedPostsPage> createState() =>
      _ProgrammerSavedPostsPageState();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        context.cs.surface;
    final textPrimary =
        context.cs.onSurface;
    final textSecondary =
        context.cs.onSurfaceVariant;

    return Container(
      color: bgColor,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceLg, DevLinkTokens.spaceSm),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                        decoration: BoxDecoration(
                          color: context.dl.warning.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        ),
                        child: Icon(Icons.bookmark_rounded,
                            color: context.dl.warning, size: DevLinkTokens.iconMd),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceMd),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Saved Projects',
                            style: TextStyle(
                              fontSize: DevLinkTokens.fontTitleLarge,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                              letterSpacing: 0,
                            ),
                          ),
                          Text(
                            '${_savedPosts.length} saved ${_savedPosts.length == 1 ? "item" : "items"}',
                            style: TextStyle(
                                fontSize: DevLinkTokens.fontMicro,
                                color: textSecondary,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? Center(
                          child: CircularProgressIndicator(color: primary))
                      : _savedPosts.isEmpty
                          ? _empty(textPrimary, textSecondary)
                          : RefreshIndicator(
                              color: primary,
                              onRefresh: _load,
                              child: ListView.builder(
                                padding:
                                    const EdgeInsetsDirectional.fromSTEB(DevLinkTokens.spaceLg, DevLinkTokens.spaceSm, DevLinkTokens.spaceLg, DevLinkTokens.space2xl),
                                itemCount: _savedPosts.length,
                                itemBuilder: (_, i) => PostCard(
                                  post: _savedPosts[i],
                                  currentUserId: widget.userId,
                                  currentUserType: 'Programmer',
                                  onChanged: _load,
                                  onOpenProfile: () =>
                                      _openProfile(_savedPosts[i].userId),
                                ),
                              ),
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
        padding: const EdgeInsets.all(DevLinkTokens.space2xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
              decoration: BoxDecoration(
                color: context.dl.warning.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.bookmark_border_rounded,
                  size: DevLinkTokens.iconHero, color: context.dl.warning),
            ),
            const SizedBox(height: DevLinkTokens.spaceLg),
            Text(
              'No Saved Posts',
              style: TextStyle(
                  fontSize: DevLinkTokens.fontTitle,
                  fontWeight: FontWeight.w700,
                  color: textPrimary),
            ),
            const SizedBox(height: DevLinkTokens.spaceXs),
            Text(
              'Tap the bookmark icon on any post to save it here',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
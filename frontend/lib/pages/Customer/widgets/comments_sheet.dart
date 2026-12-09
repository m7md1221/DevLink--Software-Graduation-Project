import '../../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../../services/media_url.dart';
import '../../../models/post_model.dart';
import '../../../services/post_service.dart';
import '../../../theme/dl_context.dart';
import '../../../theme/devlink_tokens.dart';

class CommentsSheet extends StatefulWidget {
  final int postId;
  final int currentUserId;

  const CommentsSheet({
    super.key,
    required this.postId,
    required this.currentUserId,
  });

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  List<CommentModel> _comments = [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _addedSomething = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() => _isLoading = true);
    final list = await PostService.getComments(widget.postId);
    if (!mounted) return;
    setState(() {
      _comments = list;
      _isLoading = false;
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    final result = await PostService.addComment(
      postId: widget.postId,
      userId: widget.currentUserId,
      content: text,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      _controller.clear();
      _addedSomething = true;
      await _loadComments();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(result['message'] ?? 'Something went wrong. Try again.')),
          backgroundColor: context.cs.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    setState(() => _isSending = false);
  }

  Future<void> _deleteComment(int commentId) async {
    final result = await PostService.deleteComment(
      commentId: commentId,
      userId: widget.currentUserId,
    );

    if (result['success'] == true) {
      await _loadComments();
      _addedSomething = true;
    }
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _addedSomething);
        return false;
      },
      child: Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(DevLinkTokens.radiusMd),
          ),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: DevLinkTokens.spaceSm, bottom: DevLinkTokens.spaceXs),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusXs),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DevLinkTokens.spaceLg,
                vertical: DevLinkTokens.spaceSm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: DevLinkTokens.iconMd,
                    color: textPrimary,
                  ),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Text(
                    tr('Comments'),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontBody,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: tr('Close'),
                    onPressed: () => Navigator.pop(context, _addedSomething),
                    icon: Icon(
                      Icons.close_rounded,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: context.cs.primary,
                      ),
                    )
                  : _comments.isEmpty
                      ? _empty(textSecondary)
                      : ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                          itemCount: _comments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: DevLinkTokens.spaceMd),
                          itemBuilder: (_, i) => _commentTile(_comments[i], isDark),
                        ),
            ),
            Divider(height: 1, color: borderColor),
            Container(
              padding: EdgeInsetsDirectional.fromSTEB(
                DevLinkTokens.spaceMd,
                DevLinkTokens.spaceSm,
                DevLinkTokens.spaceMd,
                8 + bottomInset,
              ),
              color: cardColor,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: DevLinkTokens.fontLabel,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: tr('Write a comment...'),
                        hintStyle: TextStyle(
                          color: textSecondary,
                          fontSize: DevLinkTokens.fontCaption,
                        ),
                        filled: true,
                        fillColor: inputFill,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: DevLinkTokens.spaceLg,
                          vertical: DevLinkTokens.spaceMd,
                        ),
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
                            color: context.cs.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Material(
                    color: context.cs.primary,
                    shape: const CircleBorder(),
                    child: Semantics(button: true, label: tr('Send comment'), child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isSending ? null : _send,
                      child: Padding(
                        padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                        child: _isSending
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: context.cs.onPrimary,
                                ),
                              )
                            : Icon(
                                Icons.send_rounded,
                                color: context.cs.onPrimary,
                                size: DevLinkTokens.iconSm,
                              ),
                      ),
                    )),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(Color textSecondary) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: DevLinkTokens.iconHero,
            color: textSecondary.withValues(alpha: 0.4),
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Text(
            tr('No comments yet'),
            style: TextStyle(
              color: textSecondary,
              fontSize: DevLinkTokens.fontBodySmall,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceXs),
          Text(
            tr('Be the first to comment!'),
            style: TextStyle(
              color: textSecondary,
              fontSize: DevLinkTokens.fontMicro,
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentTile(CommentModel c, bool isDark) {
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final cardColor = context.cs.surface;

    final isMine = c.userId == widget.currentUserId;
    final isProg = c.authorType == 'Programmer';
    final accent = isProg ? context.cs.primary : context.dl.success;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.12),
            border: Border.all(color: accent, width: 1.5),
          ),
          child: ClipOval(
            child: c.authorImage != null
                ? Image.network(
                    MediaUrl.resolve(c.authorImage),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      isProg ? Icons.code_rounded : Icons.person_rounded,
                      size: DevLinkTokens.iconSm,
                      color: accent,
                    ),
                  )
                : Icon(
                    isProg ? Icons.code_rounded : Icons.person_rounded,
                    size: DevLinkTokens.iconSm,
                    color: accent,
                  ),
          ),
        ),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        c.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontCaption,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: DevLinkTokens.spaceXs),
                    Text(
                      '• ${_timeAgo(c.createdAt)}',
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontMicro,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (isMine)
                      Semantics(button: true, label: tr('Delete comment'), child: InkWell(
                        onTap: () => _deleteComment(c.id),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: DevLinkTokens.iconSm,
                          color: context.cs.error,
                        ),
                      )),
                  ],
                ),
                const SizedBox(height: DevLinkTokens.spaceXs),
                Text(
                  c.content, textDirection: contentDirection(c.content),
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontCaption,
                    color: textPrimary,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import '../../l10n/language.dart';
import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../widgets/own_avatar_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/post_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';

class CreatePostPage extends StatefulWidget {
  final int userId;
  final String authorName;
  final String authorType;

  const CreatePostPage({
    super.key,
    required this.userId,
    required this.authorName,
    required this.authorType,
  });

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _controller = TextEditingController();
  final _picker = ImagePicker();

  final List<XFile> _images = [];
  final Map<String, Uint8List> _previewBytes = {};

  bool _isPosting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_images.length >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Maximum 10 images')),
          backgroundColor: context.dl.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final remaining = 10 - _images.length;
    final picked = await _picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1600,
    );

    if (picked.isEmpty) return;

    final selected = picked.take(remaining).toList();

    for (final f in selected) {
      if (kIsWeb) {
        final bytes = await f.readAsBytes();
        _previewBytes[f.path] = bytes;
      }
    }

    setState(() => _images.addAll(selected));
  }

  void _removeImage(int index) {
    final removed = _images[index];
    _previewBytes.remove(removed.path);
    setState(() => _images.removeAt(index));
  }

  Future<void> _post() async {
    final text = _controller.text.trim();

    if (text.isEmpty && _images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Add text or an image')),
          backgroundColor: context.dl.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isPosting = true);

    final result = await PostService.createPost(
      userId: widget.userId,
      content: text.isEmpty ? null : text,
      images: _images.isEmpty ? null : _images,
    );

    if (!mounted) return;
    setState(() => _isPosting = false);

    if (result['success'] == true) {
      _showSuccessDialog();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(result['message'] ?? 'Something went wrong. Try again.')),
          backgroundColor: context.cs.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
        ),
      );
    }
  }

  void _showSuccessDialog() {
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Padding(
            padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: context.cs.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.schedule_send_rounded,
                    color: context.cs.onPrimary,
                    size: DevLinkTokens.iconXl,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),
                Text(
                  tr('Post Submitted!'),
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontTitleLarge,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceMd),
                Text(
                  tr('Your post has been sent to the admin team for review.\n\nYou will receive an email notification once it is approved.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontCaption,
                    color: textSecondary,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceXl),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pop(context, true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.cs.primary,
                      foregroundColor: context.cs.onPrimary,
                      elevation: DevLinkTokens.elevationNone,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      ),
                    ),
                    child: Text(
                      tr('Got it'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: DevLinkTokens.fontLabel,
                        letterSpacing: 0,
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;

    // ✅ اكتشاف إذا كان ديسكتوب
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: bgColor,
      // ===== العصر الجديد للـ AppBar =====
      appBar: AppBar(
        elevation: DevLinkTokens.elevationNone,
        backgroundColor: context.cs.surfaceContainerLowest,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
          child: Material(
            color: context.cs.surfaceContainerLowest.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            child: Semantics(button: true, label: tr('Back'), child: InkWell(
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              onTap: () => Navigator.pop(context, false),
              child: Icon(Icons.arrow_back_rounded, color: context.cs.onSurface),
            )),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerLowest.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Icon(Icons.edit_note_rounded, color: context.cs.onSurface, size: DevLinkTokens.iconSm),
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Text(
              tr('Create post'),
              style: TextStyle(color: context.cs.onSurface, fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontTitle),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: DevLinkTokens.spaceSm, horizontal: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
            child: ElevatedButton(
              onPressed: _isPosting ? null : _post,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.cs.surfaceContainerLowest,
                foregroundColor: context.cs.primary,
                elevation: DevLinkTokens.elevationNone,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                padding: EdgeInsets.symmetric(horizontal: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
              ),
              child: _isPosting
                  ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: context.cs.primary))
                  : Text(tr('Post'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontLabel)),
            ),
          ),
        ],
      ),
      // ===== Body =====
      body: DLGridBackdrop(
          child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceXl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              children: [
                // ✅ كارت الإرشادات
                _buildGuidelines(isDark, cardColor, textPrimary, textSecondary),
                const SizedBox(height: DevLinkTokens.spaceLg),

                // ✅ كارت الكتابة
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (widget.authorType == 'Programmer' ? context.cs.primary : context.dl.success).withValues(alpha: 0.12),
                            ),
                            child: ClipOval(
                              child: OwnAvatarImage(
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  widget.authorType == 'Programmer' ? Icons.code_rounded : Icons.person_rounded,
                                  color: widget.authorType == 'Programmer' ? context.cs.primary : context.dl.success,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: DevLinkTokens.spaceMd),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.authorName,
                                style: TextStyle(fontSize: DevLinkTokens.fontBodySmall, fontWeight: FontWeight.w700, color: textPrimary),
                              ),
                              Text(
                                tr('Public post'),
                                style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      Divider(color: borderColor, height: 1),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      TextField(
                        controller: _controller,
                        maxLines: null,
                        minLines: 6,
                        maxLength: 5000,
                        style: TextStyle(color: textPrimary, fontSize: DevLinkTokens.fontBodySmall, height: 1.5),
                        decoration: InputDecoration(
                          hintText: tr("What's on your mind?"),
                          hintStyle: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontBodySmall),
                          filled: true,
                          fillColor: inputFill,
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
                            borderSide: BorderSide(color: context.cs.primary, width: 1.5),
                          ),
                          contentPadding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                          counterStyle: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontMicro),
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      if (_images.isNotEmpty)
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: _images.length,
                          itemBuilder: (_, i) {
                            final img = _images[i];
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  child: kIsWeb
                                      ? Image.memory(_previewBytes[img.path]!, fit: BoxFit.cover)
                                      : Image.file(File(img.path), fit: BoxFit.cover),
                                ),
                                PositionedDirectional(
                                  top: 6,
                                  end: 6,
                                  child: InkWell(
                                    onTap: () => _removeImage(i),
                                    child: Container(
                                      padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
                                      decoration: BoxDecoration(color: context.cs.shadow.withValues(alpha: 0.6), shape: BoxShape.circle),
                                      child: Icon(Icons.close_rounded, color: context.cs.onPrimary, size: DevLinkTokens.iconSm),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      SizedBox(
                        width: double.infinity,
                        child: _toolButton(
                          icon: Icons.photo_library_rounded,
                          label: tr('Add photos'),
                          color: context.dl.success,
                          onTap: _pickImages,
                          cardColor: cardColor,
                        ),
                      ),
                      if (_images.isNotEmpty) ...[
                        const SizedBox(height: DevLinkTokens.spaceMd),
                        Text(
                          trf('{n} / 10 images', {'n': _images.length}),
                          style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      )),
    );
  }

  // ✅ كارت الإرشادات (نقاط)
  Widget _buildGuidelines(bool isDark, Color cardColor, Color textPrimary, Color textSecondary) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: context.cs.error.withValues(alpha: isDark ? 0.08 : 0.04),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: context.cs.error.withValues(alpha: 0.25), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.gpp_maybe_rounded, color: context.cs.error, size: DevLinkTokens.iconMd),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                tr('Community guidelines'),
                style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: context.cs.error),
              ),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          _guidelineItem(tr('No political, religious, or offensive content.'), textSecondary),
          _guidelineItem(tr('No hate speech, discrimination, or harassment.'), textSecondary),
          _guidelineItem(tr('No spam, scams, or misleading information.'), textSecondary),
          _guidelineItem(tr('Content must align with ethical & community standards.'), textSecondary),
          const SizedBox(height: DevLinkTokens.spaceSm),
          Text(
            tr('Posts that violate these rules will be rejected by the admin.'),
            style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: context.cs.error, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _guidelineItem(String text, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: DevLinkTokens.spaceXs),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: context.cs.error, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: DevLinkTokens.spaceSm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textColor, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required Color cardColor,
  }) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: DevLinkTokens.iconMd),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontCaption),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

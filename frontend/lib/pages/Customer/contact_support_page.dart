import 'package:flutter/material.dart';
import '../../services/support_service.dart';
import '../../services/session_manager.dart';
import 'customer_support_messages_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ContactSupportPage extends StatefulWidget {
  final int userId;

  const ContactSupportPage({super.key, required this.userId});

  @override
  State<ContactSupportPage> createState() => _ContactSupportPageState();
}

class _ContactSupportPageState extends State<ContactSupportPage> with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  bool _isSending = false;
  String _userName = 'User';
  String _userEmail = '';
  int _unreadRepliesCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserInfo();
    _checkUnreadReplies();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // مراقبة حالة التطبيق (لو رجعت له من الخلفية أو من صفحة تانية)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkUnreadReplies();
    }
  }

  Future<void> _loadUserInfo() async {
    final email = await SessionManager.getEmail();
    if (!mounted) return;
    setState(() {
      _userEmail = email ?? 'user@devlink.com';
    });
  }

  Future<void> _checkUnreadReplies() async {
    final count = await SupportService.getUnreadRepliesCount(widget.userId);
    if (!mounted) return;
    setState(() {
      _unreadRepliesCount = count;
    });
  }

  Future<void> _openMessages() async {
    // بنفتح صفحة الرسائل
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerSupportMessagesPage(userId: widget.userId),
      ),
    );
    
    // أول ما نرجع من صفحة الرسائل، بنحدث العداد عشان لو اتقرت تختفي
    if (mounted) {
      _checkUnreadReplies();
    }
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);

    final result = await SupportService.sendMessage(
      userId: widget.userId,
      name: _userName,
      email: _userEmail,
      subject: _subjectController.text.trim(),
      message: _messageController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSending = false);

    if (result['success'] == true) {
      _subjectController.clear();
      _messageController.clear();
      _showSuccessDialog();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to send message'),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                    color: context.dl.success.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mark_email_read_rounded,
                    color: context.dl.success,
                    size: DevLinkTokens.iconXl,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceLg),
                Text(
                  'Message Sent!',
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontTitleLarge,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Text(
                  'We received your message and will get back to you soon.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary, height: 1.5),
                ),
                const SizedBox(height: DevLinkTokens.spaceXl),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.cs.primary,
                      foregroundColor: context.cs.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontLabel),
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
    final isDesktop = MediaQuery.of(context).size.width > 900;

    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        elevation: DevLinkTokens.elevationNone,
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(color: context.cs.surface, 
            
            
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerLowest.withOpacity(0.2),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Icon(
                Icons.support_agent_rounded,
                color: context.cs.onPrimary,
                size: DevLinkTokens.iconSm,
              ),
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Text(
              'Contact Support',
              style: TextStyle(
                color: context.cs.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: DevLinkTokens.fontBody,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceMd),
            child: Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                onTap: _openMessages,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceSm),
                  decoration: BoxDecoration(
                    color: context.cs.surfaceContainerLowest.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(color: context.cs.surfaceContainerLowest.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            Icons.message_rounded,
                            color: context.cs.onPrimary,
                            size: DevLinkTokens.iconSm,
                          ),
                          if (_unreadRepliesCount > 0)
                            PositionedDirectional(
                              top: -DevLinkTokens.spaceSm,
                              end: -DevLinkTokens.spaceSm,
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceXs),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: context.cs.error,
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusFull),
                                ),
                                child: Text(
                                  '$_unreadRepliesCount',
                                  style: TextStyle(color: context.cs.onError, fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        'Received Messages',
                        style: TextStyle(
                          color: context.cs.onPrimary,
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
        ],
      ),
      body: Stack(
        children: [
          _buildBackgroundDecorations(isDark),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 750),
              child: RefreshIndicator(
                color: context.cs.primary,
                onRefresh: _checkUnreadReplies, // سحب للتحديث
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceLg,
                      vertical: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceLg,
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.all(isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                            border: Border.all(color: borderColor, width: 1.2),
                            
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                                decoration: BoxDecoration(
                                  color: context.cs.primary.withOpacity(0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.support_agent_rounded,
                                  color: context.cs.primary,
                                  size: DevLinkTokens.iconXl,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceLg),
                              Text(
                                'Contact Support',
                                style: TextStyle(
                                  fontSize: DevLinkTokens.fontTitleLarge,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceXs),
                              Text(
                                'We usually respond within 24 hours',
                                style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: DevLinkTokens.spaceLg),
                        Container(
                          padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                            border: Border.all(color: borderColor, width: 1.2),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                                  decoration: BoxDecoration(
                                    color: inputFill,
                                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                    border: Border.all(color: borderColor, width: 1),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.check_circle_rounded, color: context.dl.success, size: DevLinkTokens.iconSm),
                                          const SizedBox(width: DevLinkTokens.spaceSm),
                                          Text(
                                            'Your Account Info',
                                            style: TextStyle(
                                              fontSize: DevLinkTokens.fontMicro,
                                              fontWeight: FontWeight.w700,
                                              color: context.dl.success,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      Row(
                                        children: [
                                          Icon(Icons.person_rounded, size: DevLinkTokens.iconSm, color: textSecondary),
                                          const SizedBox(width: DevLinkTokens.spaceXs),
                                          Text(_userName, style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textPrimary)),
                                        ],
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceXs),
                                      Row(
                                        children: [
                                          Icon(Icons.email_rounded, size: DevLinkTokens.iconSm, color: textSecondary),
                                          const SizedBox(width: DevLinkTokens.spaceXs),
                                          Text(_userEmail, style: TextStyle(fontSize: DevLinkTokens.fontCaption, color: textPrimary)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: DevLinkTokens.spaceLg),
                                Text(
                                  'Subject',
                                  style: TextStyle(fontSize: DevLinkTokens.fontCaption, fontWeight: FontWeight.w700, color: textPrimary),
                                ),
                                const SizedBox(height: DevLinkTokens.spaceSm),
                                TextFormField(
                                  controller: _subjectController,
                                  style: TextStyle(color: textPrimary, fontSize: DevLinkTokens.fontLabel),
                                  decoration: InputDecoration(
                                    hintText: 'Brief subject of your issue',
                                    hintStyle: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                                    prefixIcon: Icon(Icons.subject_rounded, color: context.cs.primary, size: DevLinkTokens.iconMd),
                                    filled: true,
                                    fillColor: inputFill,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceLg),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                      borderSide: BorderSide(color: borderColor),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                      borderSide: BorderSide(color: context.cs.primary, width: 2),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return 'Subject is required';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: DevLinkTokens.spaceLg),
                                Text(
                                  'Message',
                                  style: TextStyle(fontSize: DevLinkTokens.fontCaption, fontWeight: FontWeight.w700, color: textPrimary),
                                ),
                                const SizedBox(height: DevLinkTokens.spaceSm),
                                TextFormField(
                                  controller: _messageController,
                                  maxLines: 6,
                                  style: TextStyle(color: textPrimary, fontSize: DevLinkTokens.fontLabel),
                                  decoration: InputDecoration(
                                    hintText: 'Describe your issue in detail...',
                                    hintStyle: TextStyle(color: textSecondary, fontSize: DevLinkTokens.fontCaption),
                                    prefixIcon: Padding(
                                      padding: EdgeInsets.only(bottom: DevLinkTokens.space3xl),
                                      child: Icon(Icons.message_rounded, color: context.cs.primary, size: DevLinkTokens.iconMd),
                                    ),
                                    filled: true,
                                    fillColor: inputFill,
                                    contentPadding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                      borderSide: BorderSide(color: borderColor),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                      borderSide: BorderSide(color: context.cs.primary, width: 2),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return 'Message is required';
                                    if (v.trim().length < 10) return 'Please write at least 10 characters';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: DevLinkTokens.spaceXl),
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: ElevatedButton.icon(
                                    onPressed: _isSending ? null : _send,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: context.cs.primary,
                                      foregroundColor: context.cs.onPrimary,
                                      elevation: DevLinkTokens.elevationNone,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                      ),
                                    ),
                                    icon: _isSending
                                        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: context.cs.onPrimary))
                                        : const Icon(Icons.send_rounded, size: DevLinkTokens.iconMd),
                                    label: Text(
                                      _isSending ? 'SENDING...' : 'SEND MESSAGE',
                                      style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: DevLinkTokens.space2xl),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundDecorations(bool isDark) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            
            Positioned(
              bottom: 50,
              left: -80,
              child: _glowCircle(300, context.cs.primary.withOpacity(isDark ? 0.1 : 0.10)),
            ),
            Positioned(
              top: 150,
              left: 40,
              child: Opacity(
                opacity: isDark ? 0.05 : 0.08,
                child: Icon(Icons.forum_rounded, size: DevLinkTokens.iconHero, color: context.cs.primary),
              ),
            ),
            Positioned(
              top: 350,
              right: 60,
              child: Opacity(
                opacity: isDark ? 0.05 : 0.08,
                child: Icon(Icons.question_answer_rounded, size: DevLinkTokens.iconHero, color: context.cs.primary),
              ),
            ),
            Positioned(
              bottom: 150,
              right: 150,
              child: Opacity(
                opacity: isDark ? 0.05 : 0.08,
                child: Icon(Icons.support_agent_rounded, size: DevLinkTokens.iconHero, color: context.cs.primary),
              ),
            ),
            Positioned(
              bottom: 250,
              left: 100,
              child: Opacity(
                opacity: isDark ? 0.05 : 0.08,
                child: Icon(Icons.email_rounded, size: DevLinkTokens.iconHero, color: context.cs.primary),
              ),
            ),
            Positioned(
              top: 500,
              left: 20,
              child: Opacity(
                opacity: isDark ? 0.04 : 0.06,
                child: Icon(Icons.chat_bubble_rounded, size: DevLinkTokens.iconHero, color: context.dl.success),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glowCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
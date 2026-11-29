import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'reset_verify_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ForgotPasswordPage extends StatefulWidget {
  final String userType;

  const ForgotPasswordPage({
    super.key,
    required this.userType,
  });

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await ApiService.sendResetCode(
      _emailController.text.trim().toLowerCase(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResetVerifyPage(
            email: _emailController.text.trim().toLowerCase(),
            userType: widget.userType,
            expiresInMinutes: result.expiresInMinutes ?? 5,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: context.cs.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;
    final iconColor = context.cs.onSurface;

    return Scaffold(
      body: Stack(
        children: [
          // ===== Background =====
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(color: context.cs.surface, 
              
            ),
          ),

          // ===== Glows =====
          
          

          // ===== Content =====
          SafeArea(
            child: Column(
              children: [
                // ✅ زر الرجوع فوق ثابت
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl, DevLinkTokens.spaceMd, isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Material(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                            border: Border.all(color: borderColor, width: 1.2),
                          ),
                          child: Icon(Icons.arrow_back_rounded, color: iconColor, size: DevLinkTokens.iconMd),
                        ),
                      ),
                    ),
                  ),
                ),

                // ✅ المحتوى يبدأ من فوق (مش في النص)
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: FadeTransition(
                        opacity: _fade,
                        child: SlideTransition(
                          position: _slide,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: DevLinkTokens.spaceSm), // ✅ مسافة أقل

                                // Icon
                                Center(
                                  child: Container(
                                    width: isMobile ? 90 : 110, // ✅ صغرنا الأيقونة شوي
                                    height: isMobile ? 90 : 110,
                                    decoration: BoxDecoration(color: context.cs.primary, 
                                      
                                      shape: BoxShape.circle,
                                      
                                    ),
                                    child: Icon(
                                      Icons.lock_reset_rounded,
                                      size: isMobile ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
                                      color: context.cs.onPrimary,
                                    ),
                                  ),
                                ),
                                SizedBox(height: isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl), // ✅ مسافة أقل

                                // Title
                                Center(
                                  child: Text(
                                    'Forgot your password?',
                                    style: TextStyle(
                                      fontSize: isMobile ? DevLinkTokens.fontHeadline : DevLinkTokens.fontHeadlineLarge, // ✅ صغرنا الخط شوي
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: DevLinkTokens.spaceSm), // ✅ مسافة أقل
                                Center(
                                  child: Text(
                                    'Enter the email you signed up with and we will send you a 6-digit reset code.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: isMobile ? DevLinkTokens.fontCaption : DevLinkTokens.fontLabel,
                                      color: textSecondary,
                                      height: 1.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                SizedBox(height: isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl), // ✅ مسافة أقل

                                // Form Card
                                Container(
                                  padding: EdgeInsets.all(isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl),
                                  decoration: BoxDecoration(
                                    color: cardColor,
                                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd), // ✅ زوايا أنعم شوي
                                    border: Border.all(color: borderColor, width: 1.2),
                                    
                                  ),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Email',
                                          style: TextStyle(
                                            fontSize: DevLinkTokens.fontCaption,
                                            fontWeight: FontWeight.w700,
                                            color: context.cs.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: DevLinkTokens.spaceSm), // ✅ مسافة أقل
                                        TextFormField(
                                          controller: _emailController,
                                          keyboardType: TextInputType.emailAddress,
                                          cursorColor: context.cs.primary,
                                          style: TextStyle(
                                            fontSize: DevLinkTokens.fontBodySmall,
                                            fontWeight: FontWeight.w600,
                                            color: textPrimary,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'you@example.com',
                                            hintStyle: TextStyle(
                                              color: context.cs.onSurfaceVariant,
                                              fontSize: DevLinkTokens.fontLabel,
                                            ),
                                            prefixIcon: Icon(
                                              Icons.mail_outline_rounded,
                                              color: context.cs.primary,
                                              size: DevLinkTokens.iconMd,
                                            ),
                                            filled: true,
                                            fillColor: inputFill,
                                            contentPadding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg, vertical: DevLinkTokens.spaceLg), // ✅ حشوة أقل
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              borderSide: BorderSide(color: borderColor, width: 1.4),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              borderSide: BorderSide(color: context.cs.primary, width: 2),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              borderSide: BorderSide(color: context.cs.error, width: 1.4),
                                            ),
                                            focusedErrorBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              borderSide: BorderSide(color: context.cs.error, width: 2),
                                            ),
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return 'Email is required';
                                            }
                                            final ok = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$').hasMatch(v.trim());
                                            if (!ok) return 'Enter a valid email';
                                            return null;
                                          },
                                        ),
                                        SizedBox(height: isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl), // ✅ مسافة أقل

                                        // Send Button
                                        SizedBox(
                                          width: double.infinity,
                                          height: isMobile ? 52 : 56, // ✅ زر أقصر شوي
                                          child: Container(
                                            decoration: BoxDecoration(color: context.cs.primary, 
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              
                                              
                                            ),
                                            child: ElevatedButton(
                                              onPressed: _isLoading ? null : _onSend,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.transparent,
                                                foregroundColor: context.cs.onPrimary,
                                                shadowColor: Colors.transparent,
                                                disabledBackgroundColor: Colors.transparent,
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
                                              ),
                                              child: _isLoading
                                                  ? SizedBox(
                                                      width: 22,
                                                      height: 22,
                                                      child: CircularProgressIndicator(strokeWidth: 2.5, color: context.cs.onPrimary),
                                                    )
                                                  : const Row(
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        Icon(Icons.send_rounded, size: DevLinkTokens.iconSm),
                                                        SizedBox(width: DevLinkTokens.spaceSm),
                                                        Text(
                                                          'Send reset code',
                                                          style: TextStyle(
                                                            fontSize: DevLinkTokens.fontLabel,
                                                            fontWeight: FontWeight.w700,
                                                            letterSpacing: 0,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl), // ✅ مسافة أقل

                                const SizedBox(height: DevLinkTokens.spaceLg), // مسافة أمان تحت
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
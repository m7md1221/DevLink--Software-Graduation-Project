import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';
import 'reset_password_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ResetVerifyPage extends StatefulWidget {
  final String email;
  final String userType;
  final int expiresInMinutes;

  const ResetVerifyPage({
    super.key,
    required this.email,
    required this.userType,
    this.expiresInMinutes = 5,
  });

  @override
  State<ResetVerifyPage> createState() => _ResetVerifyPageState();
}

class _ResetVerifyPageState extends State<ResetVerifyPage> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _onDigitChanged(int index, String value) {
    if (value.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  Future<void> _verify() async {
    if (_code.length != 6) {
      _showSnack('Please enter the full 6-digit code', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.verifyResetCode(
      email: widget.email,
      code: _code,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResetPasswordPage(
            email: widget.email,
            userType: widget.userType,
            resetToken: result.data?['resetToken'] as String?,
          ),
        ),
      );
    } else {
      _showSnack(result.message, isError: true);
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
      setState(() {});
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? context.cs.error : context.dl.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.of(context).size.width < 600;

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final iconColor = context.cs.onSurface;
    final iconBg = context.cs.primaryContainer;
    final iconFg = context.cs.primary;
    final inputFill = context.cs.surface;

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
                // ✅ زر الرجوع فوق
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

                // ✅ المحتوى يبدأ من فوق
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: DevLinkTokens.spaceSm),

                            // Icon
                            Center(
                              child: Container(
                                width: isMobile ? 90 : 110,
                                height: isMobile ? 90 : 110,
                                decoration: BoxDecoration(
                                  color: iconBg,
                                  shape: BoxShape.circle,
                                  
                                ),
                                child: Icon(
                                  Icons.mark_email_read_rounded,
                                  size: isMobile ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
                                  color: iconFg,
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl),

                            // Title
                            Center(
                              child: Text(
                                'Check your email',
                                style: TextStyle(
                                  fontSize: isMobile ? DevLinkTokens.fontHeadline : DevLinkTokens.fontHeadlineLarge,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                            const SizedBox(height: DevLinkTokens.spaceSm),
                            Center(
                              child: Text(
                                'We sent a 6-digit reset code to\n${widget.email}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: isMobile ? DevLinkTokens.fontCaption : DevLinkTokens.fontLabel,
                                  color: textSecondary,
                                  height: 1.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: DevLinkTokens.spaceMd),

                            // Timer Badge
                            Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd, vertical: DevLinkTokens.spaceXs),
                                decoration: BoxDecoration(
                                  color: context.cs.primary.withOpacity(isDark ? 0.15 : 0.10),
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  border: Border.all(
                                    color: context.cs.primary.withOpacity(isDark ? 0.4 : 0.25),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.timer_outlined,
                                      color: context.cs.primary,
                                      size: DevLinkTokens.iconSm,
                                    ),
                                    const SizedBox(width: DevLinkTokens.spaceXs),
                                    Text(
                                      'Code valid for ${widget.expiresInMinutes} minutes',
                                      style: TextStyle(
                                        color: context.cs.primary,
                                        fontSize: DevLinkTokens.fontMicro,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.space2xl),

                            // Form Card
                            Container(
                              padding: EdgeInsets.all(isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceXl),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                border: Border.all(color: borderColor, width: 1.2),
                                
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Enter the code',
                                    style: TextStyle(
                                      fontSize: DevLinkTokens.fontLabel,
                                      fontWeight: FontWeight.w700,
                                      color: context.cs.onSurface,
                                    ),
                                  ),
                                  SizedBox(height: isMobile ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg),

                                  // 6 Digits
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: List.generate(6, (i) {
                                      final isFilled = _controllers[i].text.isNotEmpty;
                                      return SizedBox(
                                        width: isMobile ? 42 : 52,
                                        height: isMobile ? 54 : 66,
                                        child: TextField(
                                          controller: _controllers[i],
                                          focusNode: _focusNodes[i],
                                          textAlign: TextAlign.center,
                                          keyboardType: TextInputType.number,
                                          maxLength: 1,
                                          style: TextStyle(
                                            fontSize: isMobile ? DevLinkTokens.fontTitleLarge : DevLinkTokens.fontHeadline,
                                            fontWeight: FontWeight.w700,
                                            color: textPrimary,
                                          ),
                                          inputFormatters: [
                                            FilteringTextInputFormatter.digitsOnly,
                                          ],
                                          decoration: InputDecoration(
                                            counterText: '',
                                            filled: true,
                                            fillColor: isFilled
                                                ? context.cs.primary.withOpacity(0.15)
                                                : inputFill,
                                            contentPadding: EdgeInsets.zero,
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              borderSide: BorderSide(
                                                color: isFilled ? context.cs.primary : borderColor,
                                                width: 1.6,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                              borderSide: BorderSide(color: context.cs.primary, width: 2),
                                            ),
                                          ),
                                          onChanged: (v) => _onDigitChanged(i, v),
                                        ),
                                      );
                                    }),
                                  ),
                                  SizedBox(height: isMobile ? DevLinkTokens.spaceXl : DevLinkTokens.spaceXl),

                                  // Verify Button
                                  SizedBox(
                                    width: double.infinity,
                                    height: isMobile ? 52 : 56,
                                    child: Container(
                                      decoration: BoxDecoration(color: context.cs.primary, 
                                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                        
                                        
                                      ),
                                      child: ElevatedButton(
                                        onPressed: _isLoading ? null : _verify,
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
                                            : const Text(
                                                'Verify',
                                                style: TextStyle(
                                                  fontSize: DevLinkTokens.fontLabel,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: DevLinkTokens.spaceSm),

                                  // Resend
                                  TextButton(
                                    onPressed: _isLoading
                                        ? null
                                        : () async {
                                            final r = await ApiService.sendResetCode(widget.email);
                                            if (!mounted) return;
                                            _showSnack(r.message, isError: !r.success);
                                          },
                                    child: Text(
                                      'Resend code',
                                      style: TextStyle(
                                        color: context.cs.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: DevLinkTokens.fontCaption,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: DevLinkTokens.spaceLg),
                          ],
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
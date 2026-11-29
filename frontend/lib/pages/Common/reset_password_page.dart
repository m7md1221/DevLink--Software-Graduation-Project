import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;
  final String userType;

  /// Proof from verify-reset-code (M2.12, F9); the API refuses the reset without it.
  final String? resetToken;

  const ResetPasswordPage({
    super.key,
    required this.email,
    required this.userType,
    this.resetToken,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage
  static const double maxWidth = 1200;

  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onReset() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await ApiService.resetPassword(
      email: widget.email,
      newPassword: _passController.text,
      resetToken: widget.resetToken,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      _showSuccessDialog();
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

  void _showSuccessDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;

    // ✅ تحديد حجم مناسب للديسكتوب
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogMaxWidth = screenWidth > 1100 ? 480.0 : 400.0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: dialogMaxWidth),
            child: Padding(
              padding: EdgeInsets.all(screenWidth > 1100 ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(screenWidth > 1100 ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(
                      color: context.dl.success.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: context.dl.success,
                      size: screenWidth > 1100 ? DevLinkTokens.iconHero : DevLinkTokens.iconXl,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceLg),
                  Text(
                    'Password changed',
                    style: TextStyle(
                      fontSize: screenWidth > 1100 ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    'Your password was changed. Sign in with the new password.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: screenWidth > 1100 ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceXl),
                  SizedBox(
                    width: double.infinity,
                    height: screenWidth > 1100 ? 54 : 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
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
                        'Back to sign in',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: screenWidth > 1100 ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ كشف الوضع
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final textMuted = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final iconColor = context.cs.onSurface;
    final iconBg = context.cs.primaryContainer;
    final iconFg = context.cs.primary;

    return Scaffold(
      backgroundColor: bgColor,
      // ===== Content (Responsive + maxWidth) =====
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // ✅ نفس breakpoints الداشبورد
            final isDesktop = constraints.maxWidth > 1100;
            final isTablet = constraints.maxWidth > 700 &&
                constraints.maxWidth <= 1100;

            final hPad = isDesktop ? 40.0 : 24.0;
            final vPad = isDesktop ? 32.0 : 12.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxWidth),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: vPad,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ===== Back Button =====
                      Material(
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
                              border: Border.all(
                                color: borderColor,
                                width: 1.2,
                              ),
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: iconColor,
                              size: DevLinkTokens.iconMd,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? DevLinkTokens.space3xl : DevLinkTokens.space2xl),

                      // ===== Icon =====
                      Center(
                        child: Container(
                          width: isDesktop ? 104 : 84,
                          height: isDesktop ? 104 : 84,
                          decoration: BoxDecoration(
                            color: iconBg,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.password_rounded,
                              size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconXl,
                              color: iconFg,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),

                      // ===== Title =====
                      Center(
                        child: Text(
                          'New password',
                          style: TextStyle(
                            fontSize: isDesktop ? DevLinkTokens.fontDisplay : DevLinkTokens.fontHeadlineLarge,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                            letterSpacing: 0,
                          ),
                        ),
                      ),

                      const SizedBox(height: DevLinkTokens.spaceSm),

                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceLg),
                          child: Text(
                            'Create a strong new password for your account',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                              color: textSecondary,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? DevLinkTokens.space3xl : DevLinkTokens.space2xl),

                      // ===== Form Card =====
                      Container(
                        padding: EdgeInsets.all(isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          border: Border.all(
                            color: borderColor,
                            width: 1.2,
                          ),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'New password',
                                style: TextStyle(
                                  fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                                  fontWeight: FontWeight.w700,
                                  color: context.cs.onSurface,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceMd),
                              TextFormField(
                                controller: _passController,
                                obscureText: _obscurePass,
                                cursorColor: context.cs.primary,
                                style: TextStyle(
                                  fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                                decoration: _inputDecoration(
                                  hint: 'Enter new password',
                                  icon: Icons.lock_outline_rounded,
                                  isDark: isDark,
                                  isDesktop: isDesktop,
                                  suffix: IconButton(tooltip: _obscurePass ? 'Show password' : 'Hide password', 
                                    onPressed: () => setState(
                                        () => _obscurePass = !_obscurePass),
                                    icon: Icon(
                                      _obscurePass
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: textMuted,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Password is required';
                                  }
                                  if (v.length < 8) {
                                    return 'At least 8 characters';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: DevLinkTokens.spaceLg),

                              Text(
                                'Confirm password',
                                style: TextStyle(
                                  fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                                  fontWeight: FontWeight.w700,
                                  color: context.cs.onSurface,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceMd),
                              TextFormField(
                                controller: _confirmController,
                                obscureText: _obscureConfirm,
                                cursorColor: context.cs.primary,
                                style: TextStyle(
                                  fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                                decoration: _inputDecoration(
                                  hint: 'Re-enter new password',
                                  icon: Icons.lock_outline_rounded,
                                  isDark: isDark,
                                  isDesktop: isDesktop,
                                  suffix: IconButton(tooltip: _obscureConfirm ? 'Show password' : 'Hide password', 
                                    onPressed: () => setState(() =>
                                        _obscureConfirm = !_obscureConfirm),
                                    icon: Icon(
                                      _obscureConfirm
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: textMuted,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Please confirm your password';
                                  }
                                  if (v != _passController.text) {
                                    return 'Passwords do not match';
                                  }
                                  return null;
                                },
                              ),

                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceXl),

                              // ===== Reset Button =====
                              SizedBox(
                                width: double.infinity,
                                height: isDesktop ? 62 : 58,
                                child: Container(
                                  decoration: BoxDecoration(color: context.cs.primary, 
                                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                    
                                    
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _onReset,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      foregroundColor: context.cs.onPrimary,
                                      shadowColor: Colors.transparent,
                                      disabledBackgroundColor:
                                          Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(DevLinkTokens.radiusMd),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: context.cs.onPrimary,
                                            ),
                                          )
                                        : Text(
                                            'Reset password',
                                            style: TextStyle(
                                              fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required bool isDark,
    required bool isDesktop,
    Widget? suffix,
  }) {
    final textMuted = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;
    final iconColor = context.cs.primary;

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: textMuted,
        fontSize: DevLinkTokens.fontLabel,
      ),
      prefixIcon: Padding(
        padding: const EdgeInsetsDirectional.only(start: DevLinkTokens.spaceMd, end: DevLinkTokens.spaceXs),
        child: Icon(
          icon,
          color: iconColor,
          size: DevLinkTokens.iconMd,
        ),
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: inputFill,
      contentPadding: EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceLg,
        vertical: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: borderColor,
          width: 1.4,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: context.cs.primary,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: context.cs.error,
          width: 1.4,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: context.cs.error,
          width: 2,
        ),
      ),
    );
  }
}
import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_components.dart';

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
                      color: context.dl.success.withValues(alpha: 0.12),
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
                    tr('Password changed'),
                    style: TextStyle(
                      fontSize: screenWidth > 1100 ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    tr('Your password was changed. Sign in with the new password.'),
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
                        Navigator.of(context).popUntil((route) => route.isFirst);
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
                        tr('Back to sign in'),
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
    return DLAuthScaffold(
      title: tr('New password'),
      subtitle: trf('Choose a new password of at least 8 characters for {email}.', {'email': widget.email}),
      form: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm), child: Text(tr('New password'), style: context.tt.labelLarge)),
          TextFormField(
            controller: _passController,
            obscureText: _obscurePass,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              hintText: tr('Enter new password'),
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscurePass ? tr('Show password') : tr('Hide password'),
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
                icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return tr('Password is required');
              }
              if (v.length < 8) {
                return tr('At least 8 characters');
              }
              return null;
            },
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm), child: Text(tr('Confirm password'), style: context.tt.labelLarge)),
          TextFormField(
            controller: _confirmController,
            obscureText: _obscureConfirm,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              hintText: tr('Re-enter new password'),
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscureConfirm ? tr('Show password') : tr('Hide password'),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return tr('Please confirm your password');
              }
              if (v != _passController.text) {
                return tr('Passwords do not match');
              }
              return null;
            },
          ),
          const SizedBox(height: DevLinkTokens.spaceXl),
          FilledButton(
            onPressed: _isLoading ? null : _onReset,
            child: DLButtonLabel(tr('Reset password'), loading: _isLoading),
          ),
        ]),
      ),
    );
  }
}

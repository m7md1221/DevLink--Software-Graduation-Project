import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../Customer/customer_profile_setup_page.dart';
import '../Programmer/programmer_profile_setup_page.dart';
import 'login_page.dart'; // تأكد من المسار الصحيح
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_components.dart';

class SetPasswordPage extends StatefulWidget {
  final String email;
  final String userType;

  /// Proof from verify-code (M2.12, F8); the API refuses the sign-up without it.
  final String? signupToken;

  const SetPasswordPage({
    super.key,
    required this.email,
    required this.userType,
    this.signupToken,
  });

  @override
  State<SetPasswordPage> createState() => _SetPasswordPageState();
}

class _SetPasswordPageState extends State<SetPasswordPage> with TickerProviderStateMixin {
  late AnimationController _controller;

  final _formKey = GlobalKey<FormState>();
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await ApiService.signUp(
      email: widget.email,
      password: _passController.text,
      userType: widget.userType,
      signupToken: widget.signupToken,
    );

    // Sign-up creates the account but no session; sign in so the profile set-up
    // that follows is authorized (M2.12, F8).
    if (result.success) {
      await ApiService.login(
        email: widget.email,
        password: _passController.text,
        userType: widget.userType,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      final int userId = result.data?['userId'] ?? 0;

      if (widget.userType == 'Customer' && userId > 0) {
        await SessionManager.saveUser(
          userId: userId,
          userType: widget.userType,
          email: widget.email,
          hasProfile: false,
        );

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => CustomerProfileSetupPage(userId: userId),
          ),
          (route) => false,
        );
      } else if (widget.userType == 'Programmer' && userId > 0) {
        await SessionManager.saveUser(
          userId: userId,
          userType: widget.userType,
          email: widget.email,
          hasProfile: false,
        );

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => ProgrammerProfileSetupPage(userId: userId),
          ),
          (route) => false,
        );
      } else {
        _showSuccessDialog();
      }
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  void _showSuccessDialog() {
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;

    final screenWidth = MediaQuery.of(context).size.width;
    final dialogMaxWidth = screenWidth > 1100 ? 480.0 : 400.0;
    final isDesktop = screenWidth > 1100;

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
              padding: EdgeInsets.all(isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(
                      color: context.dl.success.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: context.dl.success,
                      size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceLg),
                  Text(
                    tr('Account created'),
                    style: TextStyle(
                      fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    tr('Your DevLink account is ready. Sign in to continue.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceXl),
                  SizedBox(
                    width: double.infinity,
                    height: isDesktop ? 54 : 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LoginPage(
                              userType: widget.userType,
                            ),
                          ),
                          (route) => false,
                        );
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
                        tr('Go to sign in'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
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

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? context.cs.error : context.dl.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DLAuthScaffold(
      title: tr('Set your password'),
      subtitle: tr('Almost done. Choose a password of at least 8 characters.'),
      form: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm), child: Text(tr('Password'), style: context.tt.labelLarge)),
          TextFormField(
            controller: _passController,
            obscureText: _obscurePass,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              hintText: tr('Enter password'),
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
              hintText: tr('Re-enter password'),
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
            onPressed: _isLoading ? null : _createAccount,
            child: DLButtonLabel(tr('Create account'), loading: _isLoading),
          ),
        ]),
      ),
    );
  }
}

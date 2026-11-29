import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../Customer/customer_profile_setup_page.dart';
import '../Programmer/programmer_profile_setup_page.dart';
import 'login_page.dart'; // تأكد من المسار الصحيح
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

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

class _SetPasswordPageState extends State<SetPasswordPage>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final _formKey = GlobalKey<FormState>();
  final _passController = TextEditingController();
  final _confirmController = TextEditingController();

  static const double maxWidth = 1200;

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
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.1, 1.0, curve: Curves.easeOutCubic),
      ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                      color: context.dl.success.withOpacity(0.12),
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
                    'Account created',
                    style: TextStyle(
                      fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    'Your DevLink account is ready. Sign in to continue.',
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
                        'Go to sign in',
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

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(color: context.cs.surface, 
              
            ),
          ),
          
          

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 1100;
                final isTablet = constraints.maxWidth > 700 &&
                    constraints.maxWidth <= 1100;

                final hPad = isDesktop ? 40.0 : 26.0;
                final vPad = isDesktop ? 32.0 : 12.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: hPad,
                        vertical: vPad,
                      ),
                      child: FadeTransition(
                        opacity: _fade,
                        child: SlideTransition(
                          position: _slide,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IconButton(tooltip: 'Back', 
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: context.cs.onPrimary,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceSm),
                              Text(
                                'Set your password',
                                style: TextStyle(
                                  color: context.cs.onPrimary,
                                  fontSize: isDesktop ? DevLinkTokens.fontDisplay : DevLinkTokens.fontHeadlineLarge,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceXs),
                              Text(
                                'Almost done. Choose a password of at least 8 characters.',
                                style: TextStyle(
                                  color: context.cs.onPrimary.withOpacity(0.8),
                                  fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                                ),
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.space3xl : DevLinkTokens.space2xl),

                              Container(
                                padding: EdgeInsets.all(isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Password',
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                                        ),
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _passController,
                                        obscureText: _obscurePass,
                                        decoration: _inputDecoration(
                                          hint: 'Enter password',
                                          icon: Icons.lock_outline_rounded,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                          suffix: IconButton(tooltip: _obscurePass ? 'Show password' : 'Hide password', 
                                            icon: Icon(
                                              _obscurePass
                                                  ? Icons.visibility_off_rounded
                                                  : Icons.visibility_rounded,
                                              color: isDark
                                                  ? context.cs.onSurfaceVariant
                                                  : context.cs.onSurfaceVariant,
                                            ),
                                            onPressed: () => setState(() =>
                                                _obscurePass = !_obscurePass),
                                          ),
                                        ),
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontLabel,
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
                                          color: textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                                        ),
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _confirmController,
                                        obscureText: _obscureConfirm,
                                        decoration: _inputDecoration(
                                          hint: 'Re-enter password',
                                          icon: Icons.lock_outline_rounded,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                          suffix: IconButton(tooltip: _obscureConfirm ? 'Show password' : 'Hide password', 
                                            icon: Icon(
                                              _obscureConfirm
                                                  ? Icons.visibility_off_rounded
                                                  : Icons.visibility_rounded,
                                              color: isDark
                                                  ? context.cs.onSurfaceVariant
                                                  : context.cs.onSurfaceVariant,
                                            ),
                                            onPressed: () => setState(() =>
                                                _obscureConfirm =
                                                    !_obscureConfirm),
                                          ),
                                        ),
                                        style: TextStyle(
                                          color: textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontLabel,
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
                                      SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),

                                      SizedBox(
                                        width: double.infinity,
                                        height: isDesktop ? 60 : 54,
                                        child: ElevatedButton(
                                          onPressed: _isLoading
                                              ? null
                                              : _createAccount,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                context.cs.primary,
                                            foregroundColor: context.cs.onPrimary,
                                            elevation: DevLinkTokens.elevationNone,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(DevLinkTokens.radiusMd),
                                            ),
                                          ),
                                          child: _isLoading
                                              ? SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    color: context.cs.onPrimary,
                                                  ),
                                                )
                                              : Text(
                                                  'Create account',
                                                  style: TextStyle(
                                                    fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                    letterSpacing: 0,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceLg),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _blurCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        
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
    final textMuted = isDark
        ? context.cs.outline
        : context.cs.outline;
    final inputFill = context.cs.surface;
    final borderColor = isDark
        ? context.cs.outlineVariant
        : Colors.transparent;

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: textMuted, fontSize: DevLinkTokens.fontLabel),
      prefixIcon: Icon(icon, color: context.cs.primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: inputFill,
      contentPadding: EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceLg,
        vertical: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(color: context.cs.primary, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(color: context.cs.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(color: context.cs.error, width: 1.8),
      ),
    );
  }
}
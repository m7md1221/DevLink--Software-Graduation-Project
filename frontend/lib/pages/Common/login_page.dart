import '../../services/display_name.dart';
import '../../l10n/language.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../services/session_manager.dart';
import '../../services/api_service.dart';
// ✅ مهم جداً لحفظ التوكن
import '../../widgets/google_sign_in_button.dart';
import '../Customer/customer_home_page.dart';
import '../Programmer/programmer_profile_setup_page.dart';
import '../Programmer/programmer_home_page.dart';
import '../admin/admin_dashboard_page.dart';
import 'forgot_password_page.dart';
import 'signup_page.dart';
import 'welcome_page.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class LoginPage extends StatefulWidget {
  final String userType;

  const LoginPage({
    super.key,
    required this.userType,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();

  bool isLoading = false;
  bool hidePassword = true;

  late AnimationController _cardController;

  @override
  void initState() {
    super.initState();

    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _cardController.forward();
  }

  @override
  void dispose() {
    _cardController.dispose();
    emailController.dispose();
    passwordController.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
    super.dispose();
  }

  String get baseUrl {
    if (kIsWeb) return 'http://localhost:5133';
    if (Platform.isAndroid) return 'http://10.0.2.2:5133';
    return 'http://localhost:5133';
  }

  Color get accentColor {
    switch (widget.userType) {
      case 'Admin':
        return context.cs.primary;
      case 'Customer':
        return context.dl.success;
      case 'Programmer':
        return context.cs.primary;
      default:
        return context.cs.primary;
    }
  }

  Color get accentDark {
    switch (widget.userType) {
      case 'Admin':
        return context.cs.primary;
      case 'Customer':
        return context.dl.success;
      case 'Programmer':
        return context.cs.primary;
      default:
        return context.cs.primary;
    }
  }

  Color get accentSoft {
    switch (widget.userType) {
      case 'Admin':
        return context.cs.primaryContainer;
      case 'Customer':
        return context.dl.successC;
      case 'Programmer':
        return context.cs.primaryContainer;
      default:
        return context.cs.primaryContainer;
    }
  }

  IconData get roleIcon {
    switch (widget.userType) {
      case 'Admin':
        return Icons.admin_panel_settings_rounded;
      case 'Customer':
        return Icons.person_rounded;
      case 'Programmer':
        return Icons.code_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  // The UI shows one language at a time; the old Arabic subtitles are kept in docs/i18n/arabic-pending.md.
  String get roleSubtitleEn {
    switch (widget.userType) {
      case 'Admin':
        return tr('Review projects, accounts and support requests.');
      case 'Customer':
        return tr('Post projects with clear requirements and compare applicants.');
      case 'Programmer':
        return tr('Find projects, apply with your plan and deliver against each requirement.');
      default:
        return tr('Sign in to continue to DevLink.');
    }
  }

  String get emailHint {
    switch (widget.userType) {
      case 'Admin':
        return 'admin@devlink.com';
      case 'Customer':
        return 'your.email@example.com';
      case 'Programmer':
        return 'dev@devlink.com';
      default:
        return tr('Enter your email');
    }
  }

  // ✅ التعديل الأساسي: استخدام ApiService.login بدلاً من http.post
  Future<void> login() async {
    if (emailController.text.trim().isEmpty || passwordController.text.isEmpty) {
      showMessage(tr('Enter your email and password.'), false);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => isLoading = true);

    try {
      final result = await ApiService.login(
        email: emailController.text.trim(),
        password: passwordController.text,
        userType: widget.userType,
      );

      if (!mounted) return;
      setState(() => isLoading = false);

      if (result.success && result.data != null) {
        final data = result.data!;
        final int userId = data['userId'] ?? 0;
        final String userType = data['userType'] ?? widget.userType;
        final String email = data['email'] ?? '';

        final bool hasProfile = userType == 'Programmer' ? (data['hasProgrammerProfile'] ?? false) : (data['hasProfile'] ?? false);

        await SessionManager.saveUser(
          userId: userId,
          userType: userType,
          email: email,
          hasProfile: hasProfile,
        );

        if (!mounted) return;
        _navigateByUserType(userType, userId, hasProfile, displayNameOf(data));
      } else {
        showMessage(result.message, false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showMessage(tr("We couldn't reach DevLink. Check your connection and try again."), false);
    }
  }

  Future<void> _handleGoogleLogin(String idToken) async {
    setState(() => isLoading = true);

    final result = await ApiService.googleLogin(
      idToken: idToken,
      userType: widget.userType,
      mode: 'login',
    );

    if (!mounted) return;
    setState(() => isLoading = false);

    if (result.success && result.data != null) {
      final data = result.data!;
      final int userId = data['userId'] ?? 0;
      final String userType = data['userType'] ?? widget.userType;
      final String email = data['email'] ?? '';

      final bool hasProfile = userType == 'Programmer' ? (data['hasProgrammerProfile'] ?? false) : (data['hasProfile'] ?? false);

      await SessionManager.saveUser(
        userId: userId,
        userType: userType,
        email: email,
        hasProfile: hasProfile,
      );

      if (!mounted) return;
      _navigateByUserType(userType, userId, hasProfile, displayNameOf(data));
    } else {
      showMessage(result.message, false);
    }
  }

  void _navigateByUserType(
    String userType,
    int userId,
    bool hasProfile,
    String displayName,
  ) {
    if (userType == 'Customer') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerHomePage(
            userId: userId,
            authorName: displayName,
            authorType: 'Customer',
          ),
        ),
      );
    } else if (userType == 'Programmer') {
      if (!hasProfile) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ProgrammerProfileSetupPage(userId: userId),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ProgrammerHomePage(
              userId: userId,
              authorName: displayName,
              authorType: 'Programmer',
            ),
          ),
        );
      }
    } else if (userType == 'Admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AdminDashboardPage(userId: userId),
        ),
      );
    }
  }

  void showMessage(String message, bool success) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
              decoration: BoxDecoration(
                color: context.cs.surfaceContainerLowest.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: Icon(
                success ? Icons.check_rounded : Icons.close_rounded,
                color: context.cs.onPrimary,
                size: DevLinkTokens.iconSm,
              ),
            ),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: DevLinkTokens.fontLabel,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: success ? context.dl.success : context.cs.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        margin: const EdgeInsets.all(DevLinkTokens.spaceLg),
        elevation: DevLinkTokens.elevationMenu,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _goToForgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ForgotPasswordPage(
          userType: widget.userType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.userType == 'Customer' || widget.userType == 'Programmer';

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(tr('Email')),
        TextField(
          controller: emailController,
          focusNode: emailFocus,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => passwordFocus.requestFocus(),
          decoration: InputDecoration(
            hintText: emailHint,
            prefixIcon: const Icon(Icons.mail_outline_rounded),
          ),
        ),
        const SizedBox(height: DevLinkTokens.spaceLg),
        _label(tr('Password')),
        TextField(
          controller: passwordController,
          focusNode: passwordFocus,
          obscureText: hidePassword,
          textInputAction: TextInputAction.done,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) {
            if (!isLoading) login();
          },
          decoration: InputDecoration(
            hintText: tr('Enter your password'),
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: hidePassword ? tr('Show password') : tr('Hide password'),
              onPressed: () => setState(() => hidePassword = !hidePassword),
              icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(onPressed: _goToForgotPassword, child: Text(tr('Forgot password?'))),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        FilledButton(
          onPressed: isLoading ? null : login,
          child: DLButtonLabel(tr('Sign in'), loading: isLoading),
        ),
        if (widget.userType != 'Admin' && !kIsWeb) ...[
          const SizedBox(height: DevLinkTokens.spaceLg),
          Row(children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DevLinkTokens.spaceMd),
              child: Text('or', style: context.tt.bodySmall),
            ),
            const Expanded(child: Divider()),
          ]),
          const SizedBox(height: DevLinkTokens.spaceLg),
          GoogleSignInButton(accentColor: context.cs.primary, onIdToken: _handleGoogleLogin),
        ],
        if (member) ...[
          const SizedBox(height: DevLinkTokens.spaceLg),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr("Don't have an account?"), style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpPage())),
                child: Text(tr('Sign up')),
              ),
            ],
          ),
        ],
      ],
    );

    return DLAuthScaffold(
      title: tr('Sign in as ${widget.userType.toLowerCase()}'),
      subtitle: roleSubtitleEn,
      // Opened directly from /admin there is nothing to go back to, so go to the welcome page.
      onBack: () => Navigator.canPop(context)
          ? Navigator.pop(context)
          : Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WelcomePage())),
      form: AutofillGroup(child: form),
    );
  }

  // Labels sit above fields, never placeholder-only (§6 Inputs).
  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
        child: Text(text, style: context.tt.labelLarge),
      );
}

import 'dart:convert';
import 'dart:io' show Platform;
import 'package:devlink/main.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/session_manager.dart';
import '../../services/api_service.dart';
import '../../services/auth_http.dart' show AuthHttp; // ✅ مهم جداً لحفظ التوكن
import '../../widgets/google_sign_in_button.dart';
import '../../widgets/theme_toggle.dart';
import '../../theme/theme_manager.dart';
import '../Customer/customer_home_page.dart';
import '../Programmer/programmer_profile_setup_page.dart';
import '../Programmer/programmer_home_page.dart';
import '../admin/admin_dashboard_page.dart';
import 'forgot_password_page.dart';
import 'signup_page.dart';
import 'welcome_page.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_top_bar.dart';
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

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();

  bool isLoading = false;
  bool hidePassword = true;

  static const double maxWidth = 1200;

  late AnimationController _cardController;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();

    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _cardFade = CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOut,
    );

    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _cardController,
        curve: Curves.easeOutCubic,
      ),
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

  String get roleSubtitleAr {
    switch (widget.userType) {
      case 'Admin':
        return 'دخول لوحة التحكم وإدارة النظام';
      case 'Customer':
        return 'تسجيل الدخول لاستعراض الخدمات وإنشاء الطلبات';
      case 'Programmer':
        return 'تسجيل الدخول لإدارة المهام وتسليم المشاريع';
      default:
        return 'تسجيل الدخول للمتابعة';
    }
  }

  String get roleSubtitleEn {
    switch (widget.userType) {
      case 'Admin':
        return 'Access the control panel & manage the system';
      case 'Customer':
        return 'Sign in to explore services & place orders';
      case 'Programmer':
        return 'Sign in to manage tasks & deliver projects';
      default:
        return 'Sign in to continue to DevLink';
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
        return 'Enter your email';
    }
  }

  // ✅ التعديل الأساسي: استخدام ApiService.login بدلاً من http.post
  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      showMessage('الرجاء إدخال البريد وكلمة المرور', false);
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

        final bool hasProfile = userType == 'Programmer'
            ? (data['hasProgrammerProfile'] ?? false)
            : (data['hasProfile'] ?? false);

        await SessionManager.saveUser(
          userId: userId,
          userType: userType,
          email: email,
          hasProfile: hasProfile,
        );

        if (!mounted) return;
        _navigateByUserType(userType, userId, hasProfile, email);
      } else {
        showMessage(result.message, false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showMessage('تعذّر الاتصال بالخادم', false);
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

      final bool hasProfile = userType == 'Programmer'
          ? (data['hasProgrammerProfile'] ?? false)
          : (data['hasProfile'] ?? false);

      await SessionManager.saveUser(
        userId: userId,
        userType: userType,
        email: email,
        hasProfile: hasProfile,
      );

      if (!mounted) return;
      _navigateByUserType(userType, userId, hasProfile, email);
    } else {
      showMessage(result.message, false);
    }
  }

  void _navigateByUserType(
    String userType,
    int userId,
    bool hasProfile,
    String email,
  ) {
    if (userType == 'Customer') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomerHomePage(
            userId: userId,
            authorName: email,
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
              authorName: email,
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
                color: context.cs.surfaceContainerLowest.withOpacity(0.22),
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
        backgroundColor:
            success ? context.dl.success : context.cs.error,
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
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 900;
    final member = widget.userType == 'Customer' || widget.userType == 'Programmer';

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Email'),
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
        _label('Password'),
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
            hintText: 'Enter your password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              tooltip: hidePassword ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => hidePassword = !hidePassword),
              icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            ),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(onPressed: _goToForgotPassword, child: const Text('Forgot password?')),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        FilledButton(
          onPressed: isLoading ? null : login,
          child: DLButtonLabel('Sign in', loading: isLoading),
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
              Text("Don't have an account?", style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignUpPage())),
                child: const Text('Sign up'),
              ),
            ],
          ),
        ],
      ],
    );

    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: context.cs.primaryContainer, borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm)),
          child: Icon(roleIcon, color: context.cs.onPrimaryContainer),
        ),
        const SizedBox(height: DevLinkTokens.spaceLg),
        Semantics(
          header: true,
          child: Text('Sign in as ${widget.userType.toLowerCase()}', style: wide ? context.tt.displaySmall : context.tt.headlineSmall),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(roleSubtitleEn, style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(roleSubtitleAr, textDirection: TextDirection.rtl, style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          // Opened directly from /admin there is nothing to go back to, so go to the welcome page.
          onPressed: () => Navigator.canPop(context)
              ? Navigator.pop(context)
              : Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WelcomePage())),
        ),
        title: const DLWordmark(size: DevLinkTokens.iconLg),
        actions: [
          ThemeToggle(themeManager: themeManager, compact: true),
          SizedBox(width: context.gutter - DevLinkTokens.spaceSm),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.space2xl),
            child: FadeTransition(
              opacity: _cardFade,
              child: SlideTransition(
                position: _cardSlide,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: AutofillGroup(
                    child: wide
                        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: Padding(padding: const EdgeInsets.only(top: DevLinkTokens.spaceXl), child: intro)),
                            const SizedBox(width: DevLinkTokens.space3xl),
                            SizedBox(width: 440, child: _formCard(form)),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            intro,
                            const SizedBox(height: DevLinkTokens.spaceXl),
                            _formCard(form),
                          ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formCard(Widget child) => Container(
        padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
        decoration: BoxDecoration(
          color: context.cs.surfaceContainerLowest,
          border: Border.all(color: context.cs.outlineVariant),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        ),
        child: child,
      );

  // Labels sit above fields, never placeholder-only (§6 Inputs).
  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
        child: Text(text, style: context.tt.labelLarge),
      );
}

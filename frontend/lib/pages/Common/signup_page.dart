import 'package:flutter/material.dart';
import 'package:devlink/main.dart' show themeManager;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../../widgets/google_sign_in_button.dart';
import '../Customer/customer_profile_setup_page.dart';
import '../Programmer/programmer_profile_setup_page.dart';
import 'verify_code_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_top_bar.dart';
import '../../widgets/theme_toggle.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final TextEditingController _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage
  static const double maxWidth = 1200;

  String? _selectedUserType;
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
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSendCode() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUserType == null) {
      _showSnack('Please choose account type', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.sendCode(
      _emailController.text.trim().toLowerCase(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VerifyCodePage(
            email: _emailController.text.trim().toLowerCase(),
            userType: _selectedUserType!,
            expiresInMinutes: result.expiresInMinutes ?? 5,
          ),
        ),
      );
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<void> _handleGoogleSignUp(String idToken) async {
    if (_selectedUserType == null) {
      _showSnack('Please choose account type first', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.googleLogin(
      idToken: idToken,
      userType: _selectedUserType!,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      final data = result.data!;
      final int userId = data['userId'] ?? 0;
      final String userType = data['userType'] ?? _selectedUserType!;
      final String email = data['email'] ?? '';
      final bool isNewUser = data['isNewUser'] == true;

      await SessionManager.saveUser(
        userId: userId,
        userType: userType,
        email: email,
        hasProfile: false,
      );

      if (!mounted) return;

      if (isNewUser) {
        if (userType == 'Customer') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => CustomerProfileSetupPage(userId: userId),
            ),
          );
        } else if (userType == 'Programmer') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ProgrammerProfileSetupPage(userId: userId),
            ),
          );
        }
      } else {
        _showSnack('Welcome back! Please login', isError: false);
      }
    } else {
      _showSnack(result.message, isError: true);
    }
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
        margin: const EdgeInsets.all(DevLinkTokens.spaceLg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final form = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm),
            child: Text('Email', style: context.tt.labelLarge),
          ),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              final ok = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$').hasMatch(v.trim());
              return ok ? null : 'Enter a valid email';
            },
          ),
          const SizedBox(height: DevLinkTokens.spaceXl),
          Text('Account type', style: context.tt.labelLarge),
          const SizedBox(height: DevLinkTokens.spaceSm),
          // Side by side when there is room; stacked on narrow phones so no word breaks.
          LayoutBuilder(
            builder: (context, box) => box.maxWidth < 340
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _typeOption('Customer', 'Post projects', Icons.person_outline_rounded),
                    const SizedBox(height: DevLinkTokens.spaceSm),
                    _typeOption('Programmer', 'Find projects', Icons.code_rounded),
                  ])
                : Row(children: [
                    Expanded(child: _typeOption('Customer', 'Post projects', Icons.person_outline_rounded)),
                    const SizedBox(width: DevLinkTokens.spaceMd),
                    Expanded(child: _typeOption('Programmer', 'Find projects', Icons.code_rounded)),
                  ]),
          ),
          const SizedBox(height: DevLinkTokens.spaceXl),
          FilledButton(
            onPressed: _isLoading ? null : _onSendCode,
            child: DLButtonLabel('Send verification code', loading: _isLoading),
          ),
          if (!kIsWeb) ...[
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
            GoogleSignInButton(accentColor: context.cs.primary, onIdToken: _handleGoogleSignUp),
          ],
          const SizedBox(height: DevLinkTokens.spaceLg),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Already have an account?', style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Sign in')),
            ],
          ),
        ],
      ),
    );

    final intro = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(header: true, child: Text('Create your account', style: wide ? context.tt.displaySmall : context.tt.headlineSmall)),
      const SizedBox(height: DevLinkTokens.spaceSm),
      Text('We email you a 6-digit code to confirm the address.', style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant)),
    ]);

    final card = Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
      decoration: BoxDecoration(
        color: context.cs.surfaceContainerLowest,
        border: Border.all(color: context.cs.outlineVariant),
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: form,
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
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
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: wide
                      ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: Padding(padding: const EdgeInsets.only(top: DevLinkTokens.spaceXl), child: intro)),
                          const SizedBox(width: DevLinkTokens.space3xl),
                          SizedBox(width: 440, child: card),
                        ])
                      : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          intro,
                          const SizedBox(height: DevLinkTokens.spaceXl),
                          card,
                        ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // One account type: a selectable card that reads as a radio button.
  Widget _typeOption(String value, String subtitle, IconData icon) {
    final selected = _selectedUserType == value;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$value. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: selected ? context.cs.primaryContainer : context.cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: selected ? context.cs.primary : context.cs.outline, width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusSm),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _selectedUserType = value),
          child: Padding(
            padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
            child: Row(children: [
              Icon(icon, color: selected ? context.cs.onPrimaryContainer : context.cs.onSurfaceVariant),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(value,
                      style: context.tt.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w600, color: selected ? context.cs.onPrimaryContainer : context.cs.onSurface)),
                  Text(subtitle,
                      style: context.tt.bodySmall?.copyWith(color: selected ? context.cs.onPrimaryContainer : context.cs.onSurfaceVariant)),
                ]),
              ),
              if (selected) Icon(Icons.check_circle_rounded, size: DevLinkTokens.iconMd, color: context.cs.primary),
            ]),
          ),
        ),
      ),
    );
  }
}

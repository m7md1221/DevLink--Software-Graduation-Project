import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'set_password_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_components.dart';

class VerifyCodePage extends StatefulWidget {
  final String email;
  final String userType;
  final int expiresInMinutes;

  const VerifyCodePage({
    super.key,
    required this.email,
    required this.userType,
    this.expiresInMinutes = 5,
  });

  @override
  State<VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends State<VerifyCodePage> with TickerProviderStateMixin {
  late AnimationController _controller;

  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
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
      _showSnack(tr('Please enter the full 6-digit code'), isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.verifyCode(
      email: widget.email,
      code: _code,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SetPasswordPage(
            email: widget.email,
            userType: widget.userType,
            signupToken: result.data?['signupToken'] as String?,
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
      title: tr('Verify your email'),
      subtitle: trf('We sent a 6-digit code to {email}.', {'email': widget.email}),
      badge: DLInfoBadge(icon: Icons.timer_outlined, text: trf('Code valid for {n} minutes', {'n': widget.expiresInMinutes})),
      form: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd), child: Text(tr('Enter the 6-digit code'), style: context.tt.labelLarge)),
        DLCodeInputRow(controllers: _controllers, focusNodes: _focusNodes, onChanged: _onDigitChanged),
        const SizedBox(height: DevLinkTokens.spaceXl),
        FilledButton(
          onPressed: _isLoading ? null : _verify,
          child: DLButtonLabel(tr('Verify'), loading: _isLoading),
        ),
        const SizedBox(height: DevLinkTokens.spaceSm),
        TextButton(
          onPressed: _isLoading
              ? null
              : () async {
                  final r = await ApiService.sendCode(widget.email);
                  if (!mounted) return;
                  _showSnack(r.message, isError: !r.success);
                },
          child: Text(tr('Resend code')),
        ),
      ]),
    );
  }
}

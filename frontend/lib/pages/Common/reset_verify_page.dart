import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'reset_password_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_components.dart';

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
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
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
      _showSnack(tr('Please enter the full 6-digit code'), isError: true);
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
      title: tr('Check your email'),
      subtitle: trf('We sent a 6-digit reset code to {email}.', {'email': widget.email}),
      badge: DLInfoBadge(icon: Icons.timer_outlined, text: trf('Code valid for {n} minutes', {'n': widget.expiresInMinutes})),
      form: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd), child: Text(tr('Enter the code'), style: context.tt.labelLarge)),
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
                  final r = await ApiService.sendResetCode(widget.email);
                  if (!mounted) return;
                  _showSnack(r.message, isError: !r.success);
                },
          child: Text(tr('Resend code')),
        ),
      ]),
    );
  }
}

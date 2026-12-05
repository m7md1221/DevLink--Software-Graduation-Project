import '../../l10n/language.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'reset_verify_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_components.dart';

class ForgotPasswordPage extends StatefulWidget {
  final String userType;

  const ForgotPasswordPage({
    super.key,
    required this.userType,
  });

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await ApiService.sendResetCode(
      _emailController.text.trim().toLowerCase(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResetVerifyPage(
            email: _emailController.text.trim().toLowerCase(),
            userType: widget.userType,
            expiresInMinutes: result.expiresInMinutes ?? 5,
          ),
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    return DLAuthScaffold(
      title: tr('Forgot your password?'),
      subtitle: tr('Enter the email you signed up with and we will send you a 6-digit reset code.'),
      form: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.only(bottom: DevLinkTokens.spaceSm), child: Text(tr('Email'), style: context.tt.labelLarge)),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(hintText: tr('you@example.com'), prefixIcon: const Icon(Icons.mail_outline_rounded)),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return tr('Email is required');
              }
              final ok = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$').hasMatch(v.trim());
              if (!ok) return tr('Enter a valid email');
              return null;
            },
          ),
          const SizedBox(height: DevLinkTokens.spaceXl),
          FilledButton(
            onPressed: _isLoading ? null : _onSend,
            child: DLButtonLabel(tr('Send reset code'), loading: _isLoading),
          ),
        ]),
      ),
    );
  }
}

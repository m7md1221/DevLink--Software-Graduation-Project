import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';
import 'set_password_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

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

class _VerifyCodePageState extends State<VerifyCodePage>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage
  static const double maxWidth = 1200;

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
      _showSnack('Please enter the full 6-digit code', isError: true);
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
    final borderColor = isDark
        ? context.cs.outlineVariant
        : Colors.transparent;
    final inputFill = context.cs.surface;

    return Scaffold(
      body: Stack(
        children: [
          // ===== Background Gradient =====
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(color: context.cs.surface, 
              
            ),
          ),
          
          

          // ===== Content (Responsive + maxWidth) =====
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // ✅ نفس breakpoints الداشبورد
                final isDesktop = constraints.maxWidth > 1100;
                final isTablet = constraints.maxWidth > 700 &&
                    constraints.maxWidth <= 1100;

                final hPad = isDesktop ? 40.0 : 26.0;
                final vPad = isDesktop ? 32.0 : 12.0;

                // ✅ حجم خانة الكود حسب الجهاز
                final boxW = isDesktop ? 56.0 : 46.0;
                final boxH = isDesktop ? 72.0 : 58.0;
                final boxFontSize = isDesktop ? 26.0 : 22.0;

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
                                'Verify your email',
                                style: TextStyle(
                                  color: context.cs.onPrimary,
                                  fontSize: isDesktop ? DevLinkTokens.fontDisplay : DevLinkTokens.fontHeadlineLarge,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceXs),
                              Text(
                                'We sent a 6-digit code to\n${widget.email}',
                                style: TextStyle(
                                  color: context.cs.onPrimary.withOpacity(0.8),
                                  fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceMd),

                              // ===== Timer Badge =====
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: DevLinkTokens.spaceMd,
                                  vertical: DevLinkTokens.spaceXs,
                                ),
                                decoration: BoxDecoration(
                                  color: context.cs.surfaceContainerLowest.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  border: Border.all(
                                    color: context.cs.surfaceContainerLowest.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.timer_outlined,
                                      color: context.cs.onPrimary,
                                      size: DevLinkTokens.iconSm,
                                    ),
                                    const SizedBox(width: DevLinkTokens.spaceXs),
                                    Text(
                                      'Code valid for ${widget.expiresInMinutes} minutes',
                                      style: TextStyle(
                                        color: context.cs.onPrimary,
                                        fontSize: DevLinkTokens.fontMicro,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.space3xl : DevLinkTokens.space2xl),

                              // ===== Form Card =====
                              Container(
                                padding: EdgeInsets.all(
                                  isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl,
                                ),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Enter the 6-digit code',
                                      style: TextStyle(
                                        color: textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                      ),
                                    ),
                                    SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),

                                    // ===== 6 Digit Inputs =====
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: List.generate(6, (i) {
                                        final isFilled =
                                            _controllers[i].text.isNotEmpty;
                                        return SizedBox(
                                          width: boxW,
                                          height: boxH,
                                          child: TextField(
                                            controller: _controllers[i],
                                            focusNode: _focusNodes[i],
                                            textAlign: TextAlign.center,
                                            keyboardType:
                                                TextInputType.number,
                                            maxLength: 1,
                                            style: TextStyle(
                                              fontSize: boxFontSize,
                                              fontWeight: FontWeight.w700,
                                              color: textPrimary,
                                            ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            decoration: InputDecoration(
                                              counterText: '',
                                              filled: true,
                                              fillColor: isFilled
                                                  ? context.cs.primary
                                                      .withOpacity(0.15)
                                                  : inputFill,
                                              contentPadding:
                                                  EdgeInsets.zero,
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(DevLinkTokens.radiusMd),
                                                borderSide: BorderSide(
                                                  color: borderColor,
                                                ),
                                              ),
                                              enabledBorder:
                                                  OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(DevLinkTokens.radiusMd),
                                                borderSide: BorderSide(
                                                  color: isFilled
                                                      ? const Color(
                                                          0xFF3B82F6)
                                                      : borderColor,
                                                  width: 1.8,
                                                ),
                                              ),
                                              focusedBorder:
                                                  OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(DevLinkTokens.radiusMd),
                                                borderSide:
                                                    BorderSide(
                                                  color: context.cs.primary,
                                                  width: 2,
                                                ),
                                              ),
                                            ),
                                            onChanged: (v) =>
                                                _onDigitChanged(i, v),
                                          ),
                                        );
                                      }),
                                    ),
                                    SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),

                                    // ===== Verify Button =====
                                    SizedBox(
                                      width: double.infinity,
                                      height: isDesktop ? 62 : 54,
                                      child: ElevatedButton(
                                        onPressed:
                                            _isLoading ? null : _verify,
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
                                                'Verify',
                                                style: TextStyle(
                                                  fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                                  fontWeight:
                                                      FontWeight.w700,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: DevLinkTokens.spaceMd),

                                    // ===== Resend =====
                                    TextButton(
                                      onPressed: _isLoading
                                          ? null
                                          : () async {
                                              final r = await ApiService
                                                  .sendCode(widget.email);
                                              if (!mounted) return;
                                              _showSnack(
                                                r.message,
                                                isError: !r.success,
                                              );
                                            },
                                      child: Text(
                                        'Resend code',
                                        style: TextStyle(
                                          color: context.cs.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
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
}
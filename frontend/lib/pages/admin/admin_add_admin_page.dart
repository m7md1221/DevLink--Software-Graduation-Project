import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class AdminAddAdminPage extends StatefulWidget {
  const AdminAddAdminPage({super.key});

  @override
  State<AdminAddAdminPage> createState() => _AdminAddAdminPageState();
}

class _AdminAddAdminPageState extends State<AdminAddAdminPage>
    with TickerProviderStateMixin {
  Color get primary => context.cs.primary;
  Color get primaryDark => context.cs.primary;
  Color get accentAmber => context.dl.warning;

  static const double maxWidth = 1200;
  static const double formMaxWidth = 700;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  int _passwordStrength = 0;

  late AnimationController _entranceController;
  late Animation<double> _fade;
  late Animation<Offset> _slideHeader;
  late Animation<Offset> _slideForm;
  late Animation<Offset> _slideButton;
  late Animation<Offset> _slideTips;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );

    _slideHeader = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
      ),
    );

    _slideForm = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.15, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _slideButton = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _slideTips = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  // ============================================================
  // PASSWORD STRENGTH
  // ============================================================
  void _checkPasswordStrength(String value) {
    int strength = 0;
    if (value.length >= 6) strength++;
    if (value.length >= 10) strength++;
    if (value.contains(RegExp(r'[A-Z]'))) strength++;
    if (value.contains(RegExp(r'[0-9]'))) strength++;
    if (value.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) strength++;

    setState(() => _passwordStrength = strength);
  }

  Color _strengthColor() {
    if (_passwordStrength <= 2) return context.cs.error;
    if (_passwordStrength <= 3) return accentAmber;
    return context.dl.success;
  }

  String _strengthText() {
    if (_passwordStrength == 0) return '';
    if (_passwordStrength <= 2) return 'Weak';
    if (_passwordStrength <= 3) return 'Medium';
    return 'Strong';
  }

  String _getStrengthHint() {
    if (_passwordStrength <= 2) {
      return 'Add uppercase, numbers, and symbols';
    }
    if (_passwordStrength <= 3) {
      return 'Almost there — add more complexity';
    }
    return 'Your password is strong 💪';
  }

  // ============================================================
  // SAVE
  // ============================================================
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final result = await ApiService.createAdmin(
      email: _emailController.text.trim().toLowerCase(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      _showSuccessDialog();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  void _showSuccessDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = isDark
        ? context.cs.outline
        : context.cs.outline;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.elasticOut,
            builder: (context, scale, child) {
              return Transform.scale(scale: scale, child: child);
            },
            child: Padding(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                    decoration: BoxDecoration(color: context.cs.primary, 
                      
                      shape: BoxShape.circle,
                      
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: context.cs.onPrimary,
                      size: DevLinkTokens.iconHero,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceLg),
                  Text(
                    'Admin Created!',
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    'The new admin account is ready to use.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: DevLinkTokens.fontCaption,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceXl),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: Container(
                      decoration: BoxDecoration(color: context.cs.primary, 
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        
                        
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.pop(context, true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: context.cs.onPrimary,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.done_all_rounded, size: DevLinkTokens.iconMd),
                            SizedBox(width: DevLinkTokens.spaceSm),
                            Text(
                              'DONE',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: DevLinkTokens.fontLabel,
                                letterSpacing: 0,
                              ),
                            ),
                          ],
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
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: context.cs.onPrimary,
              size: DevLinkTokens.iconMd,
            ),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: DevLinkTokens.fontCaption,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? context.cs.error : primary,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = isDark
        ? context.cs.surfaceContainerHigh
        : context.cs.primary;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final iconColor = context.cs.onSurface;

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

          // ===== Glow Circles =====
          
          

          // ===== Content =====
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 1100;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceLg,
                        vertical: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceMd,
                      ),
                      child: FadeTransition(
                        opacity: _fade,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ===== App Bar =====
                            SlideTransition(
                              position: _slideHeader,
                              child: _buildAppBar(
                                isDark,
                                cardColor,
                                textPrimary,
                                textSecondary,
                                borderColor,
                                iconColor,
                              ),
                            ),
                            SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),

                            // ===== Desktop: 2 Columns =====
                            if (isDesktop)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Left: Form + Button
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      children: [
                                        SlideTransition(
                                          position: _slideForm,
                                          child: _buildForm(
                                            isDark,
                                            cardColor,
                                            textPrimary,
                                            textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: DevLinkTokens.spaceLg),
                                        SlideTransition(
                                          position: _slideButton,
                                          child: _buildSaveButton(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: DevLinkTokens.spaceXl),
                                  // Right: Tips
                                  Expanded(
                                    flex: 2,
                                    child: SlideTransition(
                                      position: _slideTips,
                                      child: _buildTipsSection(
                                        isDark,
                                        cardColor,
                                        textPrimary,
                                        textSecondary,
                                        borderColor,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              // ===== Mobile: Vertical =====
                              SlideTransition(
                                position: _slideForm,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: formMaxWidth,
                                  ),
                                  child: _buildForm(
                                    isDark,
                                    cardColor,
                                    textPrimary,
                                    textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceLg),
                              SlideTransition(
                                position: _slideButton,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: formMaxWidth,
                                  ),
                                  child: _buildSaveButton(),
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceXl),
                              SlideTransition(
                                position: _slideTips,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: formMaxWidth,
                                  ),
                                  child: _buildTipsSection(
                                    isDark,
                                    cardColor,
                                    textPrimary,
                                    textSecondary,
                                    borderColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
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

  // ============================================================
  // TIPS SECTION
  // ============================================================
  Widget _buildTipsSection(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    final tips = [
      {
        'icon': Icons.security_rounded,
        'title': 'Strong Password',
        'desc': 'Use 10+ characters with mix of letters, numbers & symbols',
        'color': context.cs.error,
      },
      {
        'icon': Icons.verified_user_rounded,
        'title': 'Full Access',
        'desc': 'Admins can manage users, posts, and verify programmers',
        'color': context.dl.success,
      },
      {
        'icon': Icons.share_rounded,
        'title': 'Share Carefully',
        'desc': 'Never share admin credentials with untrusted people',
        'color': context.cs.primary,
      },
      {
        'icon': Icons.history_rounded,
        'title': 'Track Activity',
        'desc': 'All admin actions are logged for security purposes',
        'color': context.dl.warning,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
        
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Icon(
                  Icons.tips_and_updates_rounded,
                  color: primary,
                  size: DevLinkTokens.iconSm,
                ),
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                'Security Tips',
                style: TextStyle(
                  fontSize: DevLinkTokens.fontBodySmall,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),

          ...tips.asMap().entries.map((entry) {
            final index = entry.key;
            final tip = entry.value;
            final isLast = index == tips.length - 1;

            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : DevLinkTokens.spaceMd),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                    decoration: BoxDecoration(
                      color: (tip['color'] as Color).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    ),
                    child: Icon(
                      tip['icon'] as IconData,
                      color: tip['color'] as Color,
                      size: DevLinkTokens.iconSm,
                    ),
                  ),
                  const SizedBox(width: DevLinkTokens.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tip['title'] as String,
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontCaption,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: DevLinkTokens.space2xs),
                        Text(
                          tip['desc'] as String,
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontMicro,
                            color: textSecondary,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // ============================================================
  // APP BAR
  // ============================================================
  Widget _buildAppBar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
    Color iconColor,
  ) {
    return Row(
      children: [
        Material(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          elevation: isDark ? 0 : 2,
          shadowColor: primary.withOpacity(0.2),
          child: InkWell(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                border: Border.all(
                  color: borderColor,
                  width: 1.2,
                ),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: iconColor,
                size: DevLinkTokens.iconMd,
              ),
            ),
          ),
        ),
        const SizedBox(width: DevLinkTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Add New Admin',
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Container(
                    padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    ),
                    child: Icon(
                      Icons.star_rounded,
                      size: DevLinkTokens.iconSm,
                      color: primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DevLinkTokens.space2xs),
              Text(
                'Create a new admin account',
                style: TextStyle(
                  fontSize: DevLinkTokens.fontMicro,
                  color: textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        ThemeToggle(
          themeManager: themeManager,
          compact: true,
        ),
      ],
    );
  }

  // ============================================================
  // FORM
  // ============================================================
  Widget _buildForm(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                decoration: BoxDecoration(
                  
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: primary.withOpacity(0.3),
                    width: 2,
                  ),
                  
                ),
                child: Icon(
                  Icons.admin_panel_settings_rounded,
                  color: primary,
                  size: DevLinkTokens.iconXl,
                ),
              ),
            ),
            const SizedBox(height: DevLinkTokens.spaceLg),
            Center(
              child: Text(
                'Admin Account',
                style: TextStyle(
                  fontSize: DevLinkTokens.fontTitle,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ),
            const SizedBox(height: DevLinkTokens.spaceXs),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shield_rounded,
                    size: DevLinkTokens.iconSm,
                    color: textSecondary,
                  ),
                  const SizedBox(width: DevLinkTokens.spaceXs),
                  Text(
                    'Full system access',
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      color: textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DevLinkTokens.spaceXl),

            // Email
            _buildLabel('Email', isDark),
            const SizedBox(height: DevLinkTokens.spaceSm),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              cursorColor: primary,
              style: TextStyle(
                fontSize: DevLinkTokens.fontBodySmall,
                fontWeight: FontWeight.w600,
                color: context.cs.onSurface,
              ),
              decoration: _inputDecoration(
                hint: 'admin@example.com',
                icon: Icons.mail_outline_rounded,
                isDark: isDark,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Email is required';
                }
                final ok = RegExp(
                  r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$',
                ).hasMatch(v.trim());
                if (!ok) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: DevLinkTokens.spaceLg),

            // Password
            _buildLabel('Password', isDark),
            const SizedBox(height: DevLinkTokens.spaceSm),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePass,
              cursorColor: primary,
              onChanged: _checkPasswordStrength,
              style: TextStyle(
                fontSize: DevLinkTokens.fontBodySmall,
                fontWeight: FontWeight.w600,
                color: context.cs.onSurface,
              ),
              decoration: _inputDecoration(
                hint: 'At least 6 characters',
                icon: Icons.lock_outline_rounded,
                isDark: isDark,
                suffix: IconButton(tooltip: _obscurePass ? 'Show password' : 'Hide password', 
                  icon: Icon(
                    _obscurePass
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: textSecondary,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePass = !_obscurePass),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'Password is required';
                }
                if (v.length < 6) {
                  return 'At least 6 characters';
                }
                return null;
              },
            ),

            // Password Strength
            if (_passwordStrength > 0) ...[
              const SizedBox(height: DevLinkTokens.spaceMd),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: List.generate(4, (index) {
                              final isActive = index < _passwordStrength;
                              return Expanded(
                                child: Container(
                                  height: 4,
                                  margin: EdgeInsetsDirectional.only(
                                    end: index < 3 ? DevLinkTokens.spaceXs : 0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? _strengthColor()
                                        : (context.cs.outlineVariant),
                                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusXs),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(width: DevLinkTokens.spaceSm),
                        Text(
                          _strengthText(),
                          style: TextStyle(
                            fontSize: DevLinkTokens.fontMicro,
                            fontWeight: FontWeight.w700,
                            color: _strengthColor(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: DevLinkTokens.spaceXs),
                    Text(
                      _getStrengthHint(),
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontMicro,
                        color: textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: DevLinkTokens.spaceLg),

            // Confirm Password
            _buildLabel('Confirm password', isDark),
            const SizedBox(height: DevLinkTokens.spaceSm),
            TextFormField(
              controller: _confirmController,
              obscureText: _obscureConfirm,
              cursorColor: primary,
              style: TextStyle(
                fontSize: DevLinkTokens.fontBodySmall,
                fontWeight: FontWeight.w600,
                color: context.cs.onSurface,
              ),
              decoration: _inputDecoration(
                hint: 'Re-enter password',
                icon: Icons.lock_outline_rounded,
                isDark: isDark,
                suffix: IconButton(tooltip: _obscureConfirm ? 'Show password' : 'Hide password', 
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: textSecondary,
                    size: 20,
                  ),
                  onPressed: () => setState(
                    () => _obscureConfirm = !_obscureConfirm,
                  ),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'Please confirm the password';
                }
                if (v != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SAVE BUTTON
  // ============================================================
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: Container(
        decoration: BoxDecoration(color: context.cs.primary, 
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          
          
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: context.cs.onPrimary,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
          ),
          child: _isLoading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: context.cs.onPrimary,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_add_rounded, size: DevLinkTokens.iconMd),
                    SizedBox(width: DevLinkTokens.spaceSm),
                    Text(
                      'CREATE ADMIN ACCOUNT',
                      style: TextStyle(
                        fontSize: DevLinkTokens.fontLabel,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    SizedBox(width: DevLinkTokens.spaceSm),
                    Icon(Icons.arrow_forward_rounded, size: DevLinkTokens.iconSm),
                  ],
                ),
        ),
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================
  Widget _buildLabel(String text, bool isDark) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: primary,
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusXs),
          ),
        ),
        const SizedBox(width: DevLinkTokens.spaceSm),
        Text(
          text,
          style: TextStyle(
            fontSize: DevLinkTokens.fontCaption,
            fontWeight: FontWeight.w700,
            color: context.cs.onSurface,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required bool isDark,
    Widget? suffix,
  }) {
    final textMuted = context.cs.onSurfaceVariant;
    final inputFill = context.cs.surface;
    final borderColor = context.cs.outlineVariant;

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: textMuted,
        fontSize: DevLinkTokens.fontLabel,
      ),
      prefixIcon: Padding(
        padding: const EdgeInsetsDirectional.only(start: DevLinkTokens.spaceMd, end: DevLinkTokens.spaceXs),
        child: Icon(
          icon,
          color: isDark ? primary : primaryDark,
          size: DevLinkTokens.iconMd,
        ),
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: inputFill,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceLg,
        vertical: DevLinkTokens.spaceLg,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: borderColor,
          width: 1.4,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: primary,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: context.cs.error,
          width: 1.4,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        borderSide: BorderSide(
          color: context.cs.error,
          width: 2,
        ),
      ),
    );
  }

  Widget _glow(double size, Color color) {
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
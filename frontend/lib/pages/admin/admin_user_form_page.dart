import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/theme_toggle.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class AdminUserFormPage extends StatefulWidget {
  final Map<String, dynamic>? user;

  const AdminUserFormPage({super.key, this.user});

  @override
  State<AdminUserFormPage> createState() => _AdminUserFormPageState();
}

class _AdminUserFormPageState extends State<AdminUserFormPage>
    with SingleTickerProviderStateMixin {
  Color get primary => context.cs.primary;
  Color get primaryDark => context.cs.primary;

  static const double maxWidth = 1200;
  static const double formMaxWidth = 700;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _selectedType = 'Customer';
  bool _isLoading = false;
  bool _obscurePassword = true;

  bool get isEditing => widget.user != null;

  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slideHeader;
  late Animation<Offset> _slideForm;
  late Animation<Offset> _slideButton;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      _emailController.text = widget.user!['email'] ?? '';
      _selectedType = widget.user!['userType'] ?? 'Customer';
    }

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slideHeader = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
      ),
    );

    _slideForm = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _slideButton = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    ApiResult result;

    if (isEditing) {
      result = await ApiService.updateUser(
        id: widget.user!['id'],
        email: _emailController.text.trim(),
        password: _passwordController.text.trim().isEmpty
            ? null
            : _passwordController.text.trim(),
        userType: _selectedType,
      );
    } else {
      result = await ApiService.createUser(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        userType: _selectedType,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: context.cs.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          ),
          margin: const EdgeInsets.all(DevLinkTokens.spaceLg),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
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

                            // Desktop: form متمركز بعرض 700
                            if (isDesktop)
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: formMaxWidth,
                                  ),
                                  child: Column(
                                    children: [
                                      SlideTransition(
                                        position: _slideForm,
                                        child: _buildForm(
                                          isDark,
                                          cardColor,
                                          textPrimary,
                                          textSecondary,
                                          borderColor,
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
                              )
                            else ...[
                              SlideTransition(
                                position: _slideForm,
                                child: _buildForm(
                                  isDark,
                                  cardColor,
                                  textPrimary,
                                  textSecondary,
                                  borderColor,
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceLg),
                              SlideTransition(
                                position: _slideButton,
                                child: _buildSaveButton(),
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
                    isEditing ? 'Edit User' : 'Add New User',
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
                      isEditing ? Icons.edit_rounded : Icons.add_rounded,
                      size: DevLinkTokens.iconSm,
                      color: primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DevLinkTokens.space2xs),
              Text(
                isEditing
                    ? 'Update user information'
                    : 'Create a new user account',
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
    Color borderColor,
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
                hint: 'user@example.com',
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

            _buildLabel(
              isEditing
                  ? 'Password (leave empty to keep current)'
                  : 'Password',
              isDark,
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              cursorColor: primary,
              style: TextStyle(
                fontSize: DevLinkTokens.fontBodySmall,
                fontWeight: FontWeight.w600,
                color: context.cs.onSurface,
              ),
              decoration: _inputDecoration(
                hint: isEditing
                    ? 'New password (optional)'
                    : 'At least 8 characters',
                icon: Icons.lock_outline_rounded,
                isDark: isDark,
                suffix: IconButton(tooltip: _obscurePassword ? 'Show password' : 'Hide password', 
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: textSecondary,
                    size: 20,
                  ),
                  onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                ),
              ),
              validator: (v) {
                if (isEditing) {
                  if (v != null && v.isNotEmpty && v.length < 8) {
                    return 'At least 8 characters';
                  }
                  return null;
                }
                if (v == null || v.isEmpty) {
                  return 'Password is required';
                }
                if (v.length < 8) {
                  return 'At least 8 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: DevLinkTokens.spaceXl),

            _buildLabel('User type', isDark),
            const SizedBox(height: DevLinkTokens.spaceMd),
            Row(
              children: [
                Expanded(
                  child: _typeCard(
                    'Customer',
                    Icons.person_rounded,
                    context.dl.success,
                    isDark,
                    textPrimary,
                    textSecondary,
                    borderColor,
                  ),
                ),
                const SizedBox(width: DevLinkTokens.spaceSm),
                Expanded(
                  child: _typeCard(
                    'Programmer',
                    Icons.code_rounded,
                    context.cs.primary,
                    isDark,
                    textPrimary,
                    textSecondary,
                    borderColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeCard(
    String value,
    IconData icon,
    Color color,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
  ) {
    final selected = _selectedType == value;

    return InkWell(
      onTap: () => setState(() => _selectedType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceLg),
        decoration: BoxDecoration(
          color: selected
              ? color.withOpacity(isDark ? 0.20 : 0.10)
              : (context.cs.surface),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(
            color: selected ? color : borderColor,
            width: 2,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.20),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: DevLinkTokens.iconLg,
              color: selected ? color : textSecondary,
            ),
            const SizedBox(height: DevLinkTokens.spaceSm),
            Text(
              value,
              style: TextStyle(
                fontSize: DevLinkTokens.fontCaption,
                fontWeight: FontWeight.w700,
                color: selected ? color : textPrimary,
              ),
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
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isEditing
                          ? Icons.save_rounded
                          : Icons.add_circle_rounded,
                      size: DevLinkTokens.iconMd,
                    ),
                    const SizedBox(width: DevLinkTokens.spaceSm),
                    Text(
                      isEditing ? 'SAVE CHANGES' : 'CREATE USER',
                      style: const TextStyle(
                        fontSize: DevLinkTokens.fontLabel,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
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
}
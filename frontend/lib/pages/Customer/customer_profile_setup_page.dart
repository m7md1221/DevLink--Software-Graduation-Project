import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field_v2/intl_phone_field.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import 'customer_home_page.dart'; // ✅ التوجيه لصفحة البوستات
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class CustomerProfileSetupPage extends StatefulWidget {
  final int userId;

  const CustomerProfileSetupPage({
    super.key,
    required this.userId,
  });

  @override
  State<CustomerProfileSetupPage> createState() =>
      _CustomerProfileSetupPageState();
}

class _CustomerProfileSetupPageState
    extends State<CustomerProfileSetupPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _countryController = TextEditingController();
  final _cityController = TextEditingController();

  String _fullPhone = '';

  File? _imageFile;
  Uint8List? _webImageBytes;

  bool _isLoading = false;
  bool _isPickingImage = false;

  Color get accentColor => context.dl.success;
  Color get accentDark => context.dl.success;

  static const double maxWidth = 1200;

  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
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
    _nicknameController.dispose();
    _phoneController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (picked == null) {
        if (mounted) setState(() => _isPickingImage = false);
        return;
      }

      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        setState(() {
          _webImageBytes = bytes;
          _imageFile = null;
          _isPickingImage = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _imageFile = File(picked.path);
          _webImageBytes = null;
          _isPickingImage = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingImage = false);
      _showSnack('تعذّر اختيار الصورة: $e', isError: true);
    }
  }

  void _removeImage() {
    setState(() {
      _imageFile = null;
      _webImageBytes = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final phoneToSend = _fullPhone.isNotEmpty
        ? _fullPhone
        : _phoneController.text.trim();

    final result = await ApiService.createCustomerProfile(
      userId: widget.userId,
      nickname: _nicknameController.text.trim(),
      phoneNumber: phoneToSend,
      country: _countryController.text.trim(),
      city: _cityController.text.trim(),
      imageFile: _imageFile,
      imageBytes: _webImageBytes,
      imageName: 'profile.jpg',
    );

    if (!mounted) return;

    if (result.success) {
      await SessionManager.updateHasProfile(true);
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSuccessDialog();
    } else {
      setState(() => _isLoading = false);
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

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1100;
    final dialogMaxWidth = isDesktop ? 480.0 : 400.0;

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
                      color: accentColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: accentColor,
                      size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceLg),
                  Text(
                    'Profile Completed!',
                    style: TextStyle(
                      fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceSm),
                  Text(
                    'Your DevLink profile is ready. Welcome aboard!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: DevLinkTokens.spaceXl),
                  SizedBox(
                    width: double.infinity,
                    height: isDesktop ? 56 : 50,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                        color: accentColor,
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          // ✅ التوجيه لصفحة البوستات
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomerHomePage(
                                userId: widget.userId,
                                authorName: _nicknameController.text.trim(),
                                authorType: 'Customer',
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: context.cs.onPrimary,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                          ),
                        ),
                        child: Text(
                          'Continue',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                            letterSpacing: 0,
                          ),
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
            isError ? context.cs.error : accentColor,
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

    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final inputFill = context.cs.surface;
    final iconColor = context.cs.onSurface;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          
          

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 1100;
                final isTablet = constraints.maxWidth > 700 &&
                    constraints.maxWidth <= 1100;

                final hPad = isDesktop ? 40.0 : 24.0;
                final vTop = isDesktop ? 32.0 : 12.0;
                final vBottom = isDesktop ? 40.0 : 24.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: SingleChildScrollView(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        hPad,
                        vTop,
                        hPad,
                        vBottom,
                      ),
                      child: FadeTransition(
                        opacity: _fade,
                        child: SlideTransition(
                          position: _slide,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Material(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  onTap: () => Navigator.pop(context),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(DevLinkTokens.radiusMd),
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
                              SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),

                              Center(
                                child: Container(
                                  padding: EdgeInsets.all(
                                    isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        accentColor.withOpacity(0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.person_add_alt_1_rounded,
                                    size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),

                              Center(
                                child: Text(
                                  'Complete Your Profile',
                                  style: TextStyle(
                                    fontSize: isDesktop ? DevLinkTokens.fontDisplay : DevLinkTokens.fontHeadline,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceSm),
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: DevLinkTokens.spaceLg,
                                  ),
                                  child: Text(
                                    'Tell us a bit about yourself to personalize your DevLink experience',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                                      color: textSecondary,
                                      height: 1.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.space2xl),

                              Container(
                                padding: EdgeInsets.all(
                                  isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl,
                                ),
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                  border: Border.all(
                                    color: borderColor,
                                    width: 1.2,
                                  ),
                                  
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Center(
                                        child: _buildImagePicker(
                                          isDark,
                                          isDesktop: isDesktop,
                                        ),
                                      ),
                                      SizedBox(
                                        height: isDesktop ? 32 : 28,
                                      ),

                                      _buildLabel('Nickname', isDark),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _nicknameController,
                                        cursorColor: accentColor,
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: _inputDecoration(
                                          hint: 'e.g. eyas_dev',
                                          icon: Icons.badge_outlined,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                        ),
                                        validator: (v) {
                                          if (v == null ||
                                              v.trim().isEmpty) {
                                            return 'Nickname is required';
                                          }
                                          if (v.trim().length < 3) {
                                            return 'At least 3 characters';
                                          }
                                          if (v.trim().length > 50) {
                                            return 'Max 50 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel(
                                        'Phone Number',
                                        isDark,
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      IntlPhoneField(
                                        controller: _phoneController,
                                        initialCountryCode: 'PS',
                                        disableLengthCheck: false,
                                        showDropdownIcon: true,
                                        dropdownTextStyle: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: '599123456',
                                          hintStyle: TextStyle(
                                            color: textSecondary,
                                            fontSize: DevLinkTokens.fontLabel,
                                          ),
                                          counterText: '',
                                          filled: true,
                                          fillColor: inputFill,
                                          contentPadding:
                                              EdgeInsets.symmetric(
                                            horizontal: DevLinkTokens.spaceLg,
                                            vertical:
                                                isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg,
                                          ),
                                          enabledBorder:
                                              OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(DevLinkTokens.radiusMd),
                                            borderSide: BorderSide(
                                              color: borderColor,
                                              width: 1.4,
                                            ),
                                          ),
                                          focusedBorder:
                                              OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(DevLinkTokens.radiusMd),
                                            borderSide: BorderSide(
                                              color: accentColor,
                                              width: 2,
                                            ),
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(DevLinkTokens.radiusMd),
                                            borderSide:
                                                BorderSide(
                                              color: context.cs.error,
                                              width: 1.4,
                                            ),
                                          ),
                                          focusedErrorBorder:
                                              OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(DevLinkTokens.radiusMd),
                                            borderSide:
                                                BorderSide(
                                              color: context.cs.error,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        onChanged: (phone) {
                                          _fullPhone =
                                              phone.completeNumber;
                                        },
                                        validator: (phone) {
                                          if (phone == null ||
                                              phone.number
                                                  .trim()
                                                  .isEmpty) {
                                            return 'Phone is required';
                                          }
                                          if (phone.number
                                                  .trim()
                                                  .length <
                                              7) {
                                            return 'Enter a valid phone number';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel('Country', isDark),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _countryController,
                                        cursorColor: accentColor,
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: _inputDecoration(
                                          hint: 'e.g. Palestine',
                                          icon:
                                              Icons.public_outlined,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                        ),
                                        validator: (v) {
                                          if (v == null ||
                                              v.trim().isEmpty) {
                                            return 'Country is required';
                                          }
                                          if (v.trim().length < 2) {
                                            return 'At least 2 characters';
                                          }
                                          if (v.trim().length > 50) {
                                            return 'Max 50 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel(
                                        'City / Village',
                                        isDark,
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _cityController,
                                        cursorColor: accentColor,
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: _inputDecoration(
                                          hint: 'e.g. Nablus, Safleet',
                                          icon: Icons
                                              .location_city_outlined,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                        ),
                                        validator: (v) {
                                          if (v == null ||
                                              v.trim().isEmpty) {
                                            return 'City or village is required';
                                          }
                                          if (v.trim().length < 2) {
                                            return 'At least 2 characters';
                                          }
                                          if (v.trim().length > 50) {
                                            return 'Max 50 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      SizedBox(
                                        height: isDesktop ? 36 : 30,
                                      ),

                                      SizedBox(
                                        width: double.infinity,
                                        height: isDesktop ? 62 : 58,
                                        child: Container(
                                          decoration: BoxDecoration(color: context.cs.primary, 
                                            borderRadius:
                                                BorderRadius.circular(DevLinkTokens.radiusMd),
                                            
                                            
                                          ),
                                          child: ElevatedButton(
                                            onPressed: _isLoading
                                                ? null
                                                : _save,
                                            style: ElevatedButton
                                                .styleFrom(
                                              backgroundColor:
                                                  Colors.transparent,
                                              foregroundColor:
                                                  context.cs.onPrimary,
                                              shadowColor:
                                                  Colors.transparent,
                                              disabledBackgroundColor:
                                                  Colors.transparent,
                                              shape:
                                                  RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius
                                                        .circular(DevLinkTokens.radiusMd),
                                              ),
                                            ),
                                            child: _isLoading
                                                ? SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2.5,
                                                      color:
                                                          context.cs.onPrimary,
                                                    ),
                                                  )
                                                : Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const Icon(
                                                        Icons
                                                            .check_circle_rounded,
                                                        size: 18,
                                                      ),
                                                      const SizedBox(width: DevLinkTokens.spaceSm),
                                                      Text(
                                                        'SAVE & CONTINUE',
                                                        style:
                                                            TextStyle(
                                                          fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w900,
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
                              SizedBox(height: isDesktop ? DevLinkTokens.space2xl : DevLinkTokens.spaceXl),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: DevLinkTokens.iconSm,
                                    color: textSecondary,
                                  ),
                                  const SizedBox(width: DevLinkTokens.spaceXs),
                                  Text(
                                    'Your data is safe with us',
                                    style: TextStyle(
                                      color: textSecondary,
                                      fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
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

  Widget _buildImagePicker(bool isDark, {required bool isDesktop}) {
    final hasImage = _imageFile != null || _webImageBytes != null;
    final textSecondary = isDark
        ? context.cs.outline
        : context.cs.outline;
    final textMuted = isDark
        ? context.cs.outline
        : context.cs.outline;

    final imageSize = isDesktop ? 150.0 : 120.0;
    final iconSize = isDesktop ? 62.0 : 50.0;

    return Column(
      children: [
        InkWell(
          onTap: _pickImage,
          child: Stack(
            children: [
              Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.cs.surface,
                  border: Border.all(
                    color: hasImage
                        ? accentColor
                        : (isDark
                            ? context.cs.outlineVariant
                            : context.cs.outlineVariant),
                    width: 3,
                  ),
                  
                ),
                child: ClipOval(
                  child: _buildImageContent(
                    isDark,
                    imageSize: imageSize,
                    iconSize: iconSize,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceSm : DevLinkTokens.spaceSm),
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: context.cs.surfaceContainerLowest,
                      width: 2.5,
                    ),
                    
                  ),
                  child: _isPickingImage
                      ? SizedBox(
                          width: isDesktop ? 16 : 14,
                          height: isDesktop ? 16 : 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.cs.onPrimary,
                          ),
                        )
                      : Icon(
                          Icons.camera_alt_rounded,
                          color: context.cs.onPrimary,
                          size: isDesktop ? DevLinkTokens.iconSm : DevLinkTokens.iconSm,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DevLinkTokens.spaceMd),
        Text(
          hasImage ? 'Tap to change photo' : 'Tap to add a profile photo',
          style: TextStyle(
            fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
            color: hasImage ? accentColor : textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: DevLinkTokens.spaceXs),
        Text(
          'Optional • Max 2MB • JPG/PNG',
          style: TextStyle(
            fontSize: isDesktop ? DevLinkTokens.fontMicro : DevLinkTokens.fontMicro,
            color: textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (hasImage)
          TextButton.icon(
            onPressed: _removeImage,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: DevLinkTokens.iconSm,
              color: context.cs.error,
            ),
            label: Text(
              'Remove',
              style: TextStyle(
                color: context.cs.error,
                fontSize: DevLinkTokens.fontMicro,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildImageContent(
    bool isDark, {
    required double imageSize,
    required double iconSize,
  }) {
    if (kIsWeb && _webImageBytes != null) {
      return Image.memory(
        _webImageBytes!,
        fit: BoxFit.cover,
        width: imageSize,
        height: imageSize,
      );
    }
    if (!kIsWeb && _imageFile != null) {
      return Image.file(
        _imageFile!,
        fit: BoxFit.cover,
        width: imageSize,
        height: imageSize,
      );
    }
    return Icon(
      Icons.person_rounded,
      size: iconSize,
      color: isDark
          ? context.cs.onSurfaceVariant
          : context.cs.onSurfaceVariant,
    );
  }

  Widget _glowCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }

  Widget _buildLabel(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontSize: DevLinkTokens.fontCaption,
        fontWeight: FontWeight.w700,
        color: context.cs.onSurface,
        letterSpacing: 0,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required bool isDark,
    required bool isDesktop,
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
          color: isDark ? accentColor : accentDark,
          size: DevLinkTokens.iconMd,
        ),
      ),
      filled: true,
      fillColor: inputFill,
      contentPadding: EdgeInsets.symmetric(
        horizontal: DevLinkTokens.spaceLg,
        vertical: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg,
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
          color: accentColor,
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
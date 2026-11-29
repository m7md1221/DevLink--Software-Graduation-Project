import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:intl_phone_field_v2/intl_phone_field.dart';
import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import 'programmer_home_page.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ProgrammerProfileSetupPage extends StatefulWidget {
  final int userId;

  const ProgrammerProfileSetupPage({
    super.key,
    required this.userId,
  });

  @override
  State<ProgrammerProfileSetupPage> createState() =>
      _ProgrammerProfileSetupPageState();
}

class _ProgrammerProfileSetupPageState
    extends State<ProgrammerProfileSetupPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _countryController = TextEditingController();
  final _cityController = TextEditingController();
  final _specialtyController = TextEditingController();
  final _universityController = TextEditingController();
  final _linkedInController = TextEditingController();

  String _fullPhone = '';

  File? _imageFile;
  Uint8List? _webImageBytes;
  String? _imageName;

  File? _cvFile;
  Uint8List? _cvBytes;
  String? _cvName;

  File? _certFile;
  Uint8List? _certBytes;
  String? _certName;

  bool _isLoading = false;
  bool _isPickingImage = false;
  bool _isPickingCv = false;
  bool _isPickingCert = false;

  Color get accentColor => context.cs.primary;
  Color get accentDark => context.cs.primary;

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
    _specialtyController.dispose();
    _universityController.dispose();
    _linkedInController.dispose();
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
          _imageName = picked.name;
          _isPickingImage = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _imageFile = File(picked.path);
          _webImageBytes = null;
          _imageName = picked.name;
          _isPickingImage = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingImage = false);
      _showSnack('تعذّر اختيار الصورة: $e', isError: true);
    }
  }

  Future<void> _pickCv() async {
    if (_isPickingCv) return;
    setState(() => _isPickingCv = true);

    try {
      const XTypeGroup pdfGroup = XTypeGroup(
        label: 'PDF',
        extensions: ['pdf'],
      );
      final XFile? file = await openFile(acceptedTypeGroups: [pdfGroup]);

      if (file == null) {
        if (mounted) setState(() => _isPickingCv = false);
        return;
      }

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        setState(() {
          _cvBytes = bytes;
          _cvFile = null;
          _cvName = file.name;
          _isPickingCv = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _cvFile = File(file.path);
          _cvBytes = null;
          _cvName = file.name;
          _isPickingCv = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingCv = false);
      _showSnack('تعذّر اختيار الـ CV: $e', isError: true);
    }
  }

  Future<void> _pickCertificate() async {
    if (_isPickingCert) return;
    setState(() => _isPickingCert = true);

    try {
      const XTypeGroup certGroup = XTypeGroup(
        label: 'Certificate',
        extensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      final XFile? file = await openFile(acceptedTypeGroups: [certGroup]);

      if (file == null) {
        if (mounted) setState(() => _isPickingCert = false);
        return;
      }

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        setState(() {
          _certBytes = bytes;
          _certFile = null;
          _certName = file.name;
          _isPickingCert = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _certFile = File(file.path);
          _certBytes = null;
          _certName = file.name;
          _isPickingCert = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingCert = false);
      _showSnack('تعذّر اختيار الشهادة: $e', isError: true);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final phoneToSend = _fullPhone.isNotEmpty
        ? _fullPhone
        : _phoneController.text.trim();

    final result = await ApiService.createProgrammerProfile(
      userId: widget.userId,
      nickname: _nicknameController.text.trim(),
      phoneNumber: phoneToSend,
      country: _countryController.text.trim(),
      city: _cityController.text.trim(),
      specialty: _specialtyController.text.trim(),
      university: _universityController.text.trim(),
      linkedInUrl: _linkedInController.text.trim().isEmpty
          ? null
          : _linkedInController.text.trim(),
      imageFile: _imageFile,
      imageBytes: _webImageBytes,
      imageName: _imageName,
      cvFile: _cvFile,
      cvBytes: _cvBytes,
      cvName: _cvName,
      certificateFile: _certFile,
      certificateBytes: _certBytes,
      certificateName: _certName,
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
                    'Your programmer profile is ready. Welcome aboard!',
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
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProgrammerHomePage(
                                userId: widget.userId,
                                authorName: 'Programmer',
                                authorType: 'Programmer',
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
    final iconColor = context.cs.onSurface;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          
          

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 1100;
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
                                    Icons.code_rounded,
                                    size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconHero,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                              SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),

                              Center(
                                child: Text(
                                  'Programmer Profile',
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
                                    'Showcase your skills and let customers find you',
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
                                          fillColor: context.cs.surface,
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
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel('Specialty', isDark),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _specialtyController,
                                        cursorColor: accentColor,
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: _inputDecoration(
                                          hint:
                                              'e.g. Flutter, Backend, UI/UX',
                                          icon: Icons
                                              .workspace_premium_outlined,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                        ),
                                        validator: (v) {
                                          if (v == null ||
                                              v.trim().isEmpty) {
                                            return 'Specialty is required';
                                          }
                                          if (v.trim().length < 2) {
                                            return 'At least 2 characters';
                                          }
                                          if (v.trim().length > 100) {
                                            return 'Max 100 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel('University', isDark),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _universityController,
                                        cursorColor: accentColor,
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: _inputDecoration(
                                          hint:
                                              'e.g. An-Najah National University',
                                          icon: Icons.school_outlined,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                        ),
                                        validator: (v) {
                                          if (v == null ||
                                              v.trim().isEmpty) {
                                            return 'University is required';
                                          }
                                          if (v.trim().length < 2) {
                                            return 'At least 2 characters';
                                          }
                                          if (v.trim().length > 150) {
                                            return 'Max 150 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel(
                                        'LinkedIn URL (Optional)',
                                        isDark,
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      TextFormField(
                                        controller: _linkedInController,
                                        keyboardType:
                                            TextInputType.url,
                                        cursorColor: accentColor,
                                        style: TextStyle(
                                          fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontBodySmall,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                        decoration: _inputDecoration(
                                          hint:
                                              'https://linkedin.com/in/username',
                                          icon: Icons.link_rounded,
                                          isDark: isDark,
                                          isDesktop: isDesktop,
                                        ),
                                        validator: (v) {
                                          if (v == null ||
                                              v.trim().isEmpty) {
                                            return null;
                                          }
                                          final ok = RegExp(
                                            r'^https?://.+',
                                            caseSensitive: false,
                                          ).hasMatch(v.trim());
                                          if (!ok) {
                                            return 'Enter a valid URL (http/https)';
                                          }
                                          return null;
                                        },
                                      ),
                                      SizedBox(
                                        height: isDesktop ? 28 : 24,
                                      ),

                                      _buildLabel('CV (PDF)', isDark),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      _buildFilePicker(
                                        label: _cvName ??
                                            'Choose CV file',
                                        icon: Icons
                                            .description_outlined,
                                        hasFile: _cvFile != null ||
                                            _cvBytes != null,
                                        isLoading: _isPickingCv,
                                        isDark: isDark,
                                        isDesktop: isDesktop,
                                        onTap: _pickCv,
                                        onRemove: () {
                                          setState(() {
                                            _cvFile = null;
                                            _cvBytes = null;
                                            _cvName = null;
                                          });
                                        },
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceLg),

                                      _buildLabel(
                                        'Certificate (PDF / Image)',
                                        isDark,
                                      ),
                                      const SizedBox(height: DevLinkTokens.spaceSm),
                                      _buildFilePicker(
                                        label: _certName ??
                                            'Choose certificate file',
                                        icon: Icons.verified_outlined,
                                        hasFile: _certFile != null ||
                                            _certBytes != null,
                                        isLoading: _isPickingCert,
                                        isDark: isDark,
                                        isDesktop: isDesktop,
                                        onTap: _pickCertificate,
                                        onRemove: () {
                                          setState(() {
                                            _certFile = null;
                                            _certBytes = null;
                                            _certName = null;
                                          });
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
            onPressed: () {
              setState(() {
                _imageFile = null;
                _webImageBytes = null;
                _imageName = null;
              });
            },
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

  Widget _buildFilePicker({
    required String label,
    required IconData icon,
    required bool hasFile,
    required bool isLoading,
    required bool isDark,
    required bool isDesktop,
    required VoidCallback onTap,
    required VoidCallback onRemove,
  }) {
    final textPrimary = context.cs.onSurface;
    final textMuted = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;
    final iconBg = context.cs.outlineVariant;

    return InkWell(
      onTap: hasFile ? null : onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg,
          vertical: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg,
        ),
        decoration: BoxDecoration(
          color: hasFile
              ? accentColor.withOpacity(isDark ? 0.15 : 0.08)
              : (context.cs.surface),
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          border: Border.all(
            color: hasFile ? accentColor : borderColor,
            width: hasFile ? 1.8 : 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceSm : DevLinkTokens.spaceSm),
              decoration: BoxDecoration(
                color: hasFile
                    ? accentColor.withOpacity(0.15)
                    : iconBg,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: isLoading
                  ? SizedBox(
                      width: isDesktop ? 22 : 18,
                      height: isDesktop ? 22 : 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.cs.primary,
                      ),
                    )
                  : Icon(
                      hasFile ? Icons.check_circle_rounded : icon,
                      color: hasFile
                          ? accentColor
                          : (isDark
                              ? context.cs.onSurfaceVariant
                              : context.cs.onSurfaceVariant),
                      size: isDesktop ? 22 : 20,
                    ),
            ),
            const SizedBox(width: DevLinkTokens.spaceMd),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontLabel : DevLinkTokens.fontCaption,
                  fontWeight: FontWeight.w600,
                  color: hasFile ? textPrimary : textMuted,
                ),
              ),
            ),
            if (hasFile)
              IconButton(tooltip: 'Close', 
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  size: isDesktop ? DevLinkTokens.iconMd : DevLinkTokens.iconMd,
                  color: context.cs.error,
                ),
                splashRadius: 20,
              )
            else
              Icon(
                Icons.upload_file_rounded,
                size: isDesktop ? DevLinkTokens.iconMd : DevLinkTokens.iconMd,
                color: isDark
                    ? context.cs.onSurfaceVariant
                    : context.cs.onSurfaceVariant,
              ),
          ],
        ),
      ),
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
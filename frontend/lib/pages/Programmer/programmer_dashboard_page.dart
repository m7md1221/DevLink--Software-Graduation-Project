import 'dart:io';
import 'dart:typed_data';
import 'package:devlink/main.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/media_url.dart';
import '../../widgets/sign_out_dialog.dart';
import '../../services/api_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';

class ProgrammerDashboardPage extends StatefulWidget {
  final int userId;

  const ProgrammerDashboardPage({
    super.key,
    required this.userId,
  });

  @override
  State<ProgrammerDashboardPage> createState() =>
      _ProgrammerDashboardPageState();
}

class _ProgrammerDashboardPageState extends State<ProgrammerDashboardPage> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  Color get primary => context.cs.primary;
  Color get primaryDark => context.cs.primary;

  File? _cvFile;
  Uint8List? _cvBytes;
  String? _cvName;

  File? _certFile;
  Uint8List? _certBytes;
  String? _certName;

  bool _isPickingCv = false;
  bool _isPickingCert = false;
  bool _isUploadingCv = false;
  bool _isUploadingCert = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final result = await ApiService.getProgrammerProfile(widget.userId);
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result.success) _profile = result.data;
    });
  }

  Future<void> _logout() async {
    // M2.12 (F10): ends the session on the server too; offers "all devices".
    await showSignOutDialog(context);
  }

  Future<void> _openUrl(String url, String label) async {
    try {
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) _showSnack('Could not open $label', isError: true);
    } catch (e) {
      if (mounted) _showSnack('Error opening $label: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? context.cs.error : primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
      ),
    );
  }

  Future<void> _pickCv() async {
    if (_isPickingCv || _isUploadingCv) return;
    setState(() => _isPickingCv = true);
    try {
      const XTypeGroup pdfGroup = XTypeGroup(label: 'PDF', extensions: ['pdf']);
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
      await _uploadCv();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingCv = false);
      _showSnack('Could not pick CV: $e', isError: true);
    }
  }

  Future<void> _uploadCv() async {
    setState(() => _isUploadingCv = true);
    final result = await ApiService.uploadProgrammerCV(
      userId: widget.userId,
      cvFile: _cvFile,
      cvBytes: _cvBytes,
      cvName: _cvName,
    );
    if (!mounted) return;
    setState(() => _isUploadingCv = false);
    if (result.success) {
      _showSnack('CV uploaded successfully');
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<void> _deleteCv() async {
    final confirmed = await _confirmDelete('Delete CV?', 'Are you sure?');
    if (confirmed != true) return;
    setState(() => _isUploadingCv = true);
    final result = await ApiService.deleteProgrammerCV(widget.userId);
    if (!mounted) return;
    setState(() => _isUploadingCv = false);
    if (result.success) {
      _showSnack('CV deleted successfully');
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<void> _pickCertificate() async {
    if (_isPickingCert || _isUploadingCert) return;
    setState(() => _isPickingCert = true);
    try {
      const XTypeGroup certGroup =
          XTypeGroup(label: 'Certificate', extensions: ['pdf', 'jpg', 'jpeg', 'png']);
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
      await _uploadCertificate();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingCert = false);
      _showSnack('Could not pick certificate: $e', isError: true);
    }
  }

  Future<void> _uploadCertificate() async {
    setState(() => _isUploadingCert = true);
    final result = await ApiService.uploadProgrammerCertificate(
      userId: widget.userId,
      certFile: _certFile,
      certBytes: _certBytes,
      certName: _certName,
    );
    if (!mounted) return;
    setState(() => _isUploadingCert = false);
    if (result.success) {
      _showSnack(result.message);
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<void> _deleteCertificate() async {
    final confirmed = await _confirmDelete(
        'Delete Certificate?', 'Your verification will be removed.');
    if (confirmed != true) return;
    setState(() => _isUploadingCert = true);
    final result = await ApiService.deleteProgrammerCertificate(widget.userId);
    if (!mounted) return;
    setState(() => _isUploadingCert = false);
    if (result.success) {
      _showSnack('Certificate deleted successfully');
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<bool?> _confirmDelete(String title, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = context.cs.surfaceContainerLowest;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: context.cs.onSurfaceVariant)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: context.cs.error,
                foregroundColor: context.cs.onPrimary),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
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

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(child: CircularProgressIndicator(color: primary)),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: context.cs.surfaceContainerLowest,
        elevation: DevLinkTokens.elevationNone,
        automaticallyImplyLeading: false,
        title: Text(
          'My profile',
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(tooltip: 'Sign out', 
            onPressed: _logout,
            icon: Icon(Icons.logout_rounded, color: context.cs.error),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 750),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
                  decoration: BoxDecoration(color: context.cs.primary, 
                    
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: context.cs.surfaceContainerLowest, width: 3),
                        ),
                        child: ClipOval(
                          child: _profile?['hasImage'] == true
                              ? Image.network(
                                  MediaUrl.resolve(_profile?['avatarUrl'] as String?),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                      Icons.person_rounded,
                                      size: DevLinkTokens.iconXl,
                                      color: context.cs.onPrimary),
                                )
                              : Icon(Icons.person_rounded,
                                  size: DevLinkTokens.iconXl, color: context.cs.onPrimary),
                        ),
                      ),
                      const SizedBox(width: DevLinkTokens.spaceLg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _profile?['nickname'] ?? 'User',
                              style: TextStyle(
                                  fontSize: DevLinkTokens.fontTitleLarge,
                                  fontWeight: FontWeight.w700,
                                  color: context.cs.onPrimary),
                            ),
                            Text(
                              _profile?['specialty'] ?? 'Specialty',
                              style: TextStyle(
                                  fontSize: DevLinkTokens.fontLabel, color: context.cs.onPrimary),
                            ),
                            const SizedBox(height: DevLinkTokens.spaceSm),
                            if (_profile?['isVerified'] == true)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: DevLinkTokens.spaceSm, vertical: DevLinkTokens.spaceXs),
                                decoration: BoxDecoration(
                                  color: context.cs.surfaceContainerLowest.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.verified_rounded,
                                        color: context.dl.success, size: DevLinkTokens.iconSm),
                                    SizedBox(width: DevLinkTokens.spaceXs),
                                    Text('Verified',
                                        style: TextStyle(
                                            color: context.cs.onPrimary,
                                            fontSize: DevLinkTokens.fontMicro,
                                            fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceXl),
                _buildInfoCard('Phone', _profile?['phoneNumber'] ?? '-', Icons.phone_rounded, textPrimary, cardColor, borderColor),
                _buildInfoCard('City', _profile?['city'] ?? '-', Icons.location_city_rounded, textPrimary, cardColor, borderColor),
                _buildInfoCard('University', _profile?['university'] ?? '-', Icons.school_rounded, textPrimary, cardColor, borderColor),
                if (_profile?['linkedInUrl'] != null && _profile!['linkedInUrl'].toString().isNotEmpty) ...[
                  const SizedBox(height: DevLinkTokens.spaceMd),
                  InkWell(
                    onTap: () => _openUrl(_profile!['linkedInUrl'], 'LinkedIn'),
                    child: _buildInfoCard('LinkedIn', _profile!['linkedInUrl'], Icons.link_rounded, textPrimary, cardColor, borderColor, isLink: true),
                  ),
                ],
                const SizedBox(height: DevLinkTokens.spaceXl),
                Container(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(color: borderColor, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Documents',
                          style: TextStyle(
                              fontSize: DevLinkTokens.fontBody,
                              fontWeight: FontWeight.w700,
                              color: textPrimary)),
                      const SizedBox(height: DevLinkTokens.spaceLg),
                      _buildDocRow(
                        title: 'CV',
                        hasFile: _profile?['hasCV'] == true,
                        fileName: _profile?['cvName'] ?? 'cv.pdf',
                        isLoading: _isUploadingCv || _isPickingCv,
                        onView: () => _openUrl(ApiService.getProgrammerCvUrl(widget.userId), 'CV'),
                        onUpload: _pickCv,
                        onDelete: _deleteCv,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                      const Divider(),
                      _buildDocRow(
                        title: 'Certificate',
                        hasFile: _profile?['hasCertificate'] == true,
                        fileName: _profile?['certificateName'] ?? 'certificate.pdf',
                        isLoading: _isUploadingCert || _isPickingCert,
                        onView: () => _openUrl(ApiService.getProgrammerCertificateUrl(widget.userId), 'Certificate'),
                        onUpload: _pickCertificate,
                        onDelete: _deleteCertificate,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: DevLinkTokens.space2xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon, Color textPrimary, Color cardColor, Color borderColor, {bool isLink = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceMd),
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: context.cs.primary, size: DevLinkTokens.iconMd),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textPrimary.withOpacity(0.6))),
                Text(value, style: TextStyle(fontSize: DevLinkTokens.fontLabel, fontWeight: FontWeight.w700, color: isLink ? context.cs.primary : textPrimary)),
              ],
            ),
          ),
          if (isLink) Icon(Icons.open_in_new_rounded, size: DevLinkTokens.iconSm, color: context.cs.primary),
        ],
      ),
    );
  }

  Widget _buildDocRow({
    required String title,
    required bool hasFile,
    required String fileName,
    required bool isLoading,
    required VoidCallback onView,
    required VoidCallback onUpload,
    required VoidCallback onDelete,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceSm),
      child: Row(
        children: [
          Icon(hasFile ? Icons.check_circle_rounded : Icons.upload_file_rounded,
              color: hasFile ? context.dl.success : textSecondary),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary)),
                Text(hasFile ? fileName : 'No file uploaded', style: TextStyle(fontSize: DevLinkTokens.fontMicro, color: textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (isLoading)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          else ...[
            if (hasFile)
              IconButton(tooltip: 'View', onPressed: onView, icon: Icon(Icons.visibility, color: context.cs.primary, size: DevLinkTokens.iconMd)),
            IconButton(tooltip: 'Refresh', 
                onPressed: onUpload,
                icon: Icon(hasFile ? Icons.refresh : Icons.upload, color: context.dl.warning, size: DevLinkTokens.iconMd)),
            if (hasFile)
              IconButton(tooltip: 'Delete', 
                  onPressed: onDelete, icon: Icon(Icons.delete, color: context.cs.error, size: DevLinkTokens.iconMd)),
          ]
        ],
      ),
    );
  }
}
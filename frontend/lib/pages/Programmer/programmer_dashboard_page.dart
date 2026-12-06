import '../../l10n/language.dart';
import 'package:devlink/main.dart' show themeManager;
import '../../widgets/theme_toggle.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/media_url.dart';
import '../../widgets/sign_out_dialog.dart';
import '../../services/api_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_components.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../widgets/dl/engagement_widgets.dart';
import '../../widgets/dl/review_widgets.dart';
import '../../widgets/dl/specialties_editor.dart';
import '../../widgets/dl/points_widgets.dart';
import '../../widgets/dl/portfolio_widgets.dart';
import '../../widgets/dl/track_record_widgets.dart';

class ProgrammerDashboardPage extends StatefulWidget {
  final int userId;

  const ProgrammerDashboardPage({
    super.key,
    required this.userId,
  });

  @override
  State<ProgrammerDashboardPage> createState() => _ProgrammerDashboardPageState();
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

  Future<void> _openDocument(String kind, String label) async {
    final link = await ApiService.programmerDocumentLink(widget.userId, kind);
    if (!mounted) return;
    if (!link.success) {
      _showSnack(link.message, isError: true);
      return;
    }
    await _openUrl(link.data!['url'] as String, label);
  }

  Future<void> _openUrl(String url, String label) async {
    try {
      final uri = Uri.parse(url);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) _showSnack(trf('Could not open {item}', {'item': tr(label)}), isError: true);
    } catch (e) {
      if (mounted) _showSnack(trf('Error opening {item}: {error}', {'item': tr(label), 'error': e}), isError: true);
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
      final XTypeGroup pdfGroup = XTypeGroup(label: tr('PDF'), extensions: const ['pdf']);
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
      _showSnack(trf('Could not pick CV: {error}', {'error': e}), isError: true);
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
      _showSnack(tr('CV uploaded successfully'));
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<void> _deleteCv() async {
    final confirmed = await _confirmDelete(tr('Delete CV?'), tr('Are you sure?'));
    if (confirmed != true) return;
    setState(() => _isUploadingCv = true);
    final result = await ApiService.deleteProgrammerCV(widget.userId);
    if (!mounted) return;
    setState(() => _isUploadingCv = false);
    if (result.success) {
      _showSnack(tr('CV deleted successfully'));
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<void> _pickCertificate() async {
    if (_isPickingCert || _isUploadingCert) return;
    setState(() => _isPickingCert = true);
    try {
      final XTypeGroup certGroup = XTypeGroup(label: tr('Certificate'), extensions: const ['pdf', 'jpg', 'jpeg', 'png']);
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
      _showSnack(trf('Could not pick certificate: {error}', {'error': e}), isError: true);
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
    final confirmed = await _confirmDelete(tr('Delete Certificate?'), tr('Your verification will be removed.'));
    if (confirmed != true) return;
    setState(() => _isUploadingCert = true);
    final result = await ApiService.deleteProgrammerCertificate(widget.userId);
    if (!mounted) return;
    setState(() => _isUploadingCert = false);
    if (result.success) {
      _showSnack(tr('Certificate deleted successfully'));
      _loadProfile();
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  Future<bool?> _confirmDelete(String title, String message) {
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
            child: Text(tr('Cancel'), style: TextStyle(color: context.cs.onSurfaceVariant)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: context.cs.error, foregroundColor: context.cs.onPrimary),
            child: Text(tr('Delete'), style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.cs.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final name = (_profile?['nickname'] as String?)?.trim();
    final specialty = (_profile?['specialty'] as String?)?.trim();
    final linkedIn = (_profile?['linkedInUrl'] as String?)?.trim() ?? '';

    return Scaffold(
      backgroundColor: context.cs.surface,
      body: SafeArea(
        child: DLGridBackdrop(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: context.gutter, vertical: DevLinkTokens.spaceXl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: DLEntrance(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Semantics(header: true, child: Text(tr('My profile'), style: context.tt.headlineSmall)),
                              const SizedBox(height: DevLinkTokens.spaceXs),
                              Text(tr('What customers see next to your applications.'),
                                  style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
                            ]),
                          ),
                          const SizedBox(width: DevLinkTokens.spaceMd),
                          ThemeToggle(themeManager: themeManager, compact: true),
                          const SizedBox(width: DevLinkTokens.spaceSm),
                          OutlinedButton.icon(
                            onPressed: _logout,
                            icon: const Icon(Icons.logout_rounded, size: DevLinkTokens.iconSm),
                            label: Text(tr('Sign out')),
                          ),
                        ],
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLCard(
                        child: Row(
                          children: [
                            DLAvatar(
                              name: name,
                              imageUrl: _profile?['hasImage'] == true ? MediaUrl.resolve(_profile?['avatarUrl'] as String?) : null,
                              size: 72,
                            ),
                            const SizedBox(width: DevLinkTokens.spaceLg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name?.isNotEmpty == true ? name! : tr('Your name'), style: context.tt.titleLarge),
                                  const SizedBox(height: DevLinkTokens.spaceXs),
                                  Text(specialty?.isNotEmpty == true ? specialty! : tr('Add your specialty'),
                                      style: context.tt.bodyMedium?.copyWith(color: context.cs.onSurfaceVariant)),
                                  const SizedBox(height: DevLinkTokens.spaceSm),
                                  _profile?['isVerified'] == true
                                      ? DLStatusChip(label: tr('Verified'), icon: Icons.verified_rounded, kind: DLChipKind.success)
                                      : DLStatusChip(label: tr('Not verified yet'), icon: Icons.hourglass_empty_rounded, kind: DLChipKind.neutral),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLSectionHeader(tr('Details')),
                      DLCard(
                        child: Column(
                          children: [
                            DLSummaryRow(tr('Phone'), _text('phoneNumber')),
                            const Divider(height: 1),
                            DLSummaryRow(tr('City'), _text('city')),
                            const Divider(height: 1),
                            DLSummaryRow(tr('University'), _text('university')),
                            if (linkedIn.isNotEmpty) ...[
                              const Divider(height: 1),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  onPressed: () => _openUrl(linkedIn, 'LinkedIn'),
                                  icon: const Icon(Icons.open_in_new_rounded, size: DevLinkTokens.iconSm),
                                  label: Text(tr('Open LinkedIn profile')),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLPointsCard(
                        points: (_profile?['points'] as Map?)?.cast<String, dynamic>(),
                        onHowItWorks: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HowPointsWorkPage())),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLSpecialtiesEditor(
                        key: ValueKey('specialties-${_profile?['domains']}'),
                        initial: [for (final d in (_profile?['domains'] as List? ?? const [])) '$d'],
                        save: (domains) async {
                          final result = await ApiService.updateProgrammerDomains(widget.userId, domains);
                          return result.success ? null : result.message;
                        },
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLTrackRecord(record: (_profile?['trackRecord'] as Map?)?.cast<String, dynamic>()),
                      if (DLPortfolio.from(_profile?['portfolio']) case final portfolio when portfolio.isNotEmpty) ...[
                        const SizedBox(height: DevLinkTokens.spaceLg),
                        DLPortfolio(entries: portfolio),
                      ],
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLProfileReviews(reviews: (_profile?['reviews'] as Map?)?.cast<String, dynamic>()),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLSectionHeader(tr('Documents'), subtitle: tr('An admin checks these to verify your profile.')),
                      DLCard(
                        child: Column(
                          children: [
                            _buildDocRow(
                              title: tr('CV'),
                              hasFile: _profile?['hasCV'] == true,
                              fileName: _profile?['cvName'] ?? 'cv.pdf',
                              isLoading: _isUploadingCv || _isPickingCv,
                              onView: () => _openDocument('cv', 'CV'),
                              onUpload: _pickCv,
                              onDelete: _deleteCv,
                            ),
                            const Divider(height: 1),
                            _buildDocRow(
                              title: tr('Certificate'),
                              hasFile: _profile?['hasCertificate'] == true,
                              fileName: _profile?['certificateName'] ?? 'certificate.pdf',
                              isLoading: _isUploadingCert || _isPickingCert,
                              onView: () => _openDocument('certificate', tr('Certificate')),
                              onUpload: _pickCertificate,
                              onDelete: _deleteCertificate,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: DevLinkTokens.spaceXl),
                      DLSettingsCard(themeManager: themeManager),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _text(String key) {
    final v = (_profile?[key] as String?)?.trim() ?? '';
    return v.isEmpty ? '—' : v;
  }

  Widget _buildDocRow({
    required String title,
    required bool hasFile,
    required String fileName,
    required bool isLoading,
    required VoidCallback onView,
    required VoidCallback onUpload,
    required VoidCallback onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceMd),
      child: Row(
        children: [
          Icon(hasFile ? Icons.check_circle_rounded : Icons.description_outlined,
              color: hasFile ? context.dl.success : context.cs.onSurfaceVariant, size: DevLinkTokens.iconLg),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.tt.titleSmall),
                Text(hasFile ? fileName : tr('No file uploaded'),
                    style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (isLoading)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          else
            Wrap(
              spacing: DevLinkTokens.spaceXs,
              children: [
                if (hasFile) TextButton(onPressed: onView, child: Text(tr('View'))),
                TextButton(onPressed: onUpload, child: Text(hasFile ? tr('Replace') : tr('Upload'))),
                if (hasFile)
                  IconButton(
                    tooltip: trf('Delete {item}', {'item': title}),
                    onPressed: onDelete,
                    icon: Icon(Icons.delete_outline_rounded, color: context.cs.error, size: DevLinkTokens.iconMd),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

import '../../services/private_document.dart';
import '../../l10n/language.dart';
import 'package:devlink/main.dart';
import 'package:flutter/material.dart';
import '../../services/media_url.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../services/engagement_service.dart' show ratingLabel;
import '../../widgets/theme_toggle.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';

class AdminVerificationDetailsPage extends StatefulWidget {
  final Map<String, dynamic> programmer;

  const AdminVerificationDetailsPage({
    super.key,
    required this.programmer,
  });

  @override
  State<AdminVerificationDetailsPage> createState() => _AdminVerificationDetailsPageState();
}

class _AdminVerificationDetailsPageState extends State<AdminVerificationDetailsPage> {
  Color get primary => context.cs.primary;
  Color get accentGreen => context.dl.success;
  Color get accentAmber => context.dl.warning;
  Color get accentRed => context.cs.error;

  // ✅ نفس maxWidth المستخدم في AdminDashboardPage
  static const double maxWidth = 1200;

  bool _isLoading = false;
  late bool _isVerified;

  bool get _needsCertificate => !_isVerified && widget.programmer['hasCertificate'] != true;

  int get userId => widget.programmer['userId'] ?? 0;

  @override
  void initState() {
    super.initState();
    _isVerified = widget.programmer['isVerified'] == true;
  }

  Future<void> _openDocument(String kind, String label) async {
    final link = await ApiService.programmerDocumentLink(userId, kind);
    if (!mounted) return;
    if (!link.success) {
      _showSnack(link.message, isError: true);
      return;
    }
    final outcome = await openPrivateDocument(link.data!['url'] as String, fallbackName: kind == 'cv' ? 'cv.pdf' : 'certificate');
    if (!mounted) return;
    if (outcome == DocumentOutcome.failed) _showSnack(trf('Could not open {item}', {'item': tr(label)}), isError: true);
    if (outcome == DocumentOutcome.saved) _showSnack(trf('{item} saved', {'item': tr(label)}));
  }

  Future<void> _openUrl(String url, String label) async {
    try {
      final uri = Uri.parse(url);
      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        _showSnack(trf('Could not open {item}', {'item': tr(label)}), isError: true);
      }
    } catch (e) {
      if (mounted) _showSnack(tr('Something went wrong. Try again.'), isError: true);
    }
  }

  Future<void> _toggleVerification() async {
    setState(() => _isLoading = true);

    final result = _isVerified ? await ApiService.unverifyProgrammer(userId) : await ApiService.verifyProgrammer(userId);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      setState(() => _isVerified = !_isVerified);
      _showSnack(result.message, isError: false);
    } else {
      _showSnack(result.message, isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? accentRed : accentGreen,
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

    final nickname = widget.programmer['nickname'] ?? tr('User');
    final email = widget.programmer['email'] ?? '';
    final specialty = widget.programmer['specialty'] ?? '-';
    final university = widget.programmer['university'] ?? '-';
    final country = widget.programmer['country'] ?? '-';
    final city = widget.programmer['city'] ?? '-';
    final phone = widget.programmer['phoneNumber'] ?? '-';
    final linkedInUrl = widget.programmer['linkedInUrl'] ?? '';
    final rating = ratingLabel(widget.programmer['rating'] as num?, widget.programmer['ratingCount'] as int? ?? 0);
    final hasImage = widget.programmer['hasImage'] == true;
    final hasCV = widget.programmer['hasCV'] == true;
    final hasCertificate = widget.programmer['hasCertificate'] == true;

    final statusColor = _isVerified ? accentGreen : accentAmber;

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
            decoration: BoxDecoration(
              color: context.cs.surface,
            ),
          ),

          // ===== Content (Responsive + maxWidth) =====
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // ✅ نفس breakpoints الداشبورد
                final isDesktop = constraints.maxWidth > 1100;

                final hPad = isDesktop ? 40.0 : 20.0;
                final vTop = isDesktop ? 24.0 : 12.0;
                final vBottom = isDesktop ? 60.0 : 30.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxWidth),
                    child: DLGridBackdrop(
                        child: SingleChildScrollView(
                      padding: EdgeInsetsDirectional.fromSTEB(hPad, vTop, hPad, vBottom),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildAppBar(
                            isDark,
                            cardColor,
                            textPrimary,
                            textSecondary,
                            borderColor,
                            iconColor,
                            isDesktop: isDesktop,
                          ),
                          SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                          _buildProfileHeader(
                            nickname,
                            email,
                            hasImage,
                            statusColor,
                            isDark,
                            cardColor,
                            textPrimary,
                            textSecondary,
                            isDesktop: isDesktop,
                          ),
                          SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                          _buildInfoCard(
                            phone: phone,
                            country: country,
                            city: city,
                            specialty: specialty,
                            university: university,
                            rating: rating,
                            linkedInUrl: linkedInUrl,
                            isDark: isDark,
                            cardColor: cardColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            isDesktop: isDesktop,
                          ),
                          SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
                          _buildDocumentsCard(
                            hasCV,
                            hasCertificate,
                            isDark,
                            cardColor,
                            textPrimary,
                            textSecondary,
                            isDesktop: isDesktop,
                          ),
                          SizedBox(height: isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceXl),
                          _buildActionButton(
                            isDark,
                            cardColor,
                            isDesktop: isDesktop,
                          ),
                        ],
                      ),
                    )),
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
  // APP BAR (مع ThemeToggle) — responsive
  // ============================================================
  Widget _buildAppBar(
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
    Color iconColor, {
    required bool isDesktop,
  }) {
    return Row(
      children: [
        Material(
          color: cardColor,
          borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
          elevation: isDark ? 0 : 2,
          child: Semantics(button: true, label: tr('Back'), child: InkWell(
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            onTap: () => Navigator.pop(
              context,
              _isVerified != (widget.programmer['isVerified'] == true),
            ),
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
          )),
        ),
        const SizedBox(width: DevLinkTokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Verification'),
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontHeadline : DevLinkTokens.fontTitleLarge,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: DevLinkTokens.space2xs),
              Text(
                tr('Review applicant details'),
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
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
  // PROFILE HEADER — responsive
  // ============================================================
  Widget _buildProfileHeader(
    String nickname,
    String email,
    bool hasImage,
    Color statusColor,
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary, {
    required bool isDesktop,
  }) {
    final avatarSize = isDesktop ? 92.0 : 78.0;

    return Container(
      padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Row(
        children: [
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: statusColor, width: 3),
            ),
            child: ClipOval(
              child: hasImage
                  ? Image.network(
                      MediaUrl.resolve(widget.programmer['avatarUrl'] as String?),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: statusColor.withValues(alpha: 0.12),
                        child: Icon(
                          Icons.person_rounded,
                          color: statusColor,
                          size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconXl,
                        ),
                      ),
                    )
                  : Container(
                      color: statusColor.withValues(alpha: 0.12),
                      child: Icon(
                        Icons.person_rounded,
                        color: statusColor,
                        size: isDesktop ? DevLinkTokens.iconHero : DevLinkTokens.iconXl,
                      ),
                    ),
            ),
          ),
          SizedBox(width: isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceLg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontTitleLarge : DevLinkTokens.fontTitle,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceXs),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: DevLinkTokens.spaceSm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DevLinkTokens.spaceSm,
                    vertical: DevLinkTokens.spaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isVerified ? Icons.verified_rounded : Icons.pending_rounded,
                        size: DevLinkTokens.iconSm,
                        color: statusColor,
                      ),
                      const SizedBox(width: DevLinkTokens.spaceXs),
                      Text(
                        _isVerified ? tr('Verified') : tr('Pending review'),
                        style: TextStyle(
                          fontSize: DevLinkTokens.fontMicro,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFO CARD — responsive
  // ============================================================
  Widget _buildInfoCard({
    required String phone,
    required String country,
    required String city,
    required String specialty,
    required String university,
    required String rating,
    required String linkedInUrl,
    required bool isDark,
    required Color cardColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool isDesktop,
  }) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.badge_outlined,
                size: DevLinkTokens.iconSm,
                color: isDark ? context.cs.primary : primary,
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                tr('Profile information'),
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontLabel,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          _infoRow(Icons.phone_outlined, tr('Phone'), phone, isDark, textPrimary, textSecondary),
          _infoRow(Icons.public_outlined, tr('Country'), country, isDark, textPrimary, textSecondary),
          _infoRow(Icons.location_city_outlined, tr('City'), city, isDark, textPrimary, textSecondary),
          _infoRow(
            Icons.workspace_premium_outlined,
            tr('Specialty'),
            specialty,
            isDark,
            textPrimary,
            textSecondary,
          ),
          _infoRow(Icons.school_outlined, tr('University'), university, isDark, textPrimary, textSecondary),
          _infoRow(
            Icons.star_outline_rounded,
            tr('Rating'),
            rating,
            isDark,
            textPrimary,
            textSecondary,
          ),
          if (linkedInUrl.isNotEmpty)
            InkWell(
              onTap: () => _openUrl(linkedInUrl, 'LinkedIn'),
              child: _infoRow(
                Icons.link_rounded,
                'LinkedIn',
                linkedInUrl,
                isDark,
                textPrimary,
                textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DevLinkTokens.spaceXs),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.20 : 0.10),
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: Icon(
              icon,
              size: DevLinkTokens.iconSm,
              color: isDark ? context.cs.primary : primary,
            ),
          ),
          const SizedBox(width: DevLinkTokens.spaceMd),
          Text(
            '${tr(label)}: ',
            style: TextStyle(
              fontSize: DevLinkTokens.fontMicro,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: DevLinkTokens.fontCaption,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DOCUMENTS CARD — responsive
  // ============================================================
  Widget _buildDocumentsCard(
    bool hasCV,
    bool hasCertificate,
    bool isDark,
    Color cardColor,
    Color textPrimary,
    Color textSecondary, {
    required bool isDesktop,
  }) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceXl : DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.folder_outlined,
                size: DevLinkTokens.iconSm,
                color: context.cs.primary,
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Text(
                tr('Documents'),
                style: TextStyle(
                  fontSize: isDesktop ? DevLinkTokens.fontBody : DevLinkTokens.fontLabel,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          if (hasCV)
            _documentButton(
              icon: Icons.description_rounded,
              label: tr('View CV'),
              color: context.cs.primary,
              isDark: isDark,
              onTap: () => _openDocument('cv', 'CV'),
            ),
          if (hasCV && hasCertificate) const SizedBox(height: DevLinkTokens.spaceSm),
          if (hasCertificate)
            _documentButton(
              icon: Icons.verified_rounded,
              label: tr('View certificate'),
              color: context.dl.success,
              isDark: isDark,
              onTap: () => _openDocument('certificate', tr('Certificate')),
            ),
          if (!hasCV && !hasCertificate)
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: DevLinkTokens.iconSm,
                    color: textSecondary,
                  ),
                  const SizedBox(width: DevLinkTokens.spaceSm),
                  Text(
                    tr('No documents uploaded'),
                    style: TextStyle(
                      fontSize: DevLinkTokens.fontMicro,
                      color: textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _documentButton({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DevLinkTokens.spaceMd,
            vertical: DevLinkTokens.spaceMd,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.15 : 0.08),
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(
              color: color.withValues(alpha: isDark ? 0.4 : 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                ),
                child: Icon(icon, color: color, size: DevLinkTokens.iconSm),
              ),
              const SizedBox(width: DevLinkTokens.spaceMd),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: DevLinkTokens.fontCaption,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              Icon(
                Icons.open_in_new_rounded,
                size: DevLinkTokens.iconSm,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ACTION BUTTON — responsive
  // ============================================================
  Widget _buildActionButton(
    bool isDark,
    Color cardColor, {
    required bool isDesktop,
  }) {
    final color = _needsCertificate ? accentAmber : (_isVerified ? accentRed : accentGreen);
    final icon = _isVerified ? Icons.cancel_rounded : Icons.verified_rounded;
    final label = _isVerified ? 'UNVERIFY' : tr('Verify programmer');
    final desc = _needsCertificate
        ? tr('Waiting for the programmer to upload a certificate')
        : (_isVerified ? tr('Remove verification badge from this programmer') : tr('Grant verification badge to this programmer'));

    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(isDesktop ? DevLinkTokens.spaceLg : DevLinkTokens.spaceMd),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.12 : 0.08),
            borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            border: Border.all(
              color: color.withValues(alpha: isDark ? 0.3 : 0.25),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: DevLinkTokens.iconSm,
                color: color,
              ),
              const SizedBox(width: DevLinkTokens.spaceSm),
              Expanded(
                child: Text(
                  desc,
                  style: TextStyle(
                    fontSize: isDesktop ? DevLinkTokens.fontCaption : DevLinkTokens.fontMicro,
                    fontWeight: FontWeight.w600,
                    color: color,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DevLinkTokens.spaceLg),
        SizedBox(
          width: double.infinity,
          height: isDesktop ? 62 : 58,
          child: Container(
            decoration: BoxDecoration(
              color: _needsCertificate ? context.cs.surfaceContainerHighest : context.cs.primary,
              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
            ),
            child: ElevatedButton(
              onPressed: _isLoading || _needsCertificate ? null : _toggleVerification,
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
                        Icon(icon, size: DevLinkTokens.iconMd),
                        const SizedBox(width: DevLinkTokens.spaceSm),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: isDesktop ? DevLinkTokens.fontBodySmall : DevLinkTokens.fontLabel,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

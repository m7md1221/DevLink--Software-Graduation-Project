import '../../l10n/language.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../widgets/dl/dl_components.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../services/api_service.dart';
import '../../services/engagement_service.dart';
import '../../theme/dl_context.dart';
import '../../theme/devlink_tokens.dart';
import '../../widgets/dl/dl_brand.dart';
import '../../widgets/dl/dl_widgets.dart';
import '../../widgets/dl/engagement_widgets.dart' show DLCard;
import '../../widgets/dl/finance_widgets.dart';
import '../../widgets/dl/health_widgets.dart';

class AdminStatisticsPage extends StatefulWidget {
  const AdminStatisticsPage({super.key});

  @override
  State<AdminStatisticsPage> createState() => _AdminStatisticsPageState();
}

class _AdminStatisticsPageState extends State<AdminStatisticsPage> {
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _finance;
  Map<String, dynamic>? _health;
  bool _isLoading = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    final statsCall = ApiService.getAdminStatistics(), financeCall = EngagementService.adminFinance();
    final healthCall = EngagementService.adminHealth();
    final result = await statsCall, finance = await financeCall, health = await healthCall;
    if (!mounted) return;
    setState(() {
      _stats = result.data;
      _finance = finance.ok ? finance.body : null;
      _health = health.ok ? health.body : null;
      _isLoading = false;
    });
  }

  Future<void> _refreshHealth() async {
    final health = await EngagementService.adminHealth();
    if (!mounted || !health.ok) return;
    setState(() => _health = health.body);
  }

  Future<void> _exportPdf() async {
    if (_stats == null) return;
    setState(() => _isExporting = true);

    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(DevLinkTokens.space2xl),
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(tr('DevLink Statistics'), style: const pw.TextStyle(fontSize: DevLinkTokens.fontHeadline, fontWeight: pw.FontWeight.bold)),
                  pw.Text(DateTime.now().toString().split(' ')[0]),
                ],
              ),
            ),
            pw.SizedBox(height: DevLinkTokens.spaceLg),
            pw.Container(
              padding: const pw.EdgeInsets.all(DevLinkTokens.spaceMd),
              decoration: pw.BoxDecoration(
                color: PdfColors.red50,
                border: pw.Border.all(color: PdfColors.red, width: 1),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(DevLinkTokens.radiusMd)),
              ),
              child: pw.Text(
                tr('CONFIDENTIAL: This data is private and only for the admin. Do not share with anyone.'),
                style: const pw.TextStyle(fontSize: DevLinkTokens.fontMicro, color: PdfColors.red, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: DevLinkTokens.spaceXl),
            pw.Text(tr('Overview'), style: const pw.TextStyle(fontSize: DevLinkTokens.fontTitle, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: DevLinkTokens.spaceMd),
            pw.TableHelper.fromTextArray(
              headers: ['Metric', 'Value'],
              data: [
                ['Total Users', '${_stats!['totalUsers'] ?? 0}'],
                ['Customers', '${_stats!['customers'] ?? 0}'],
                ['Programmers', '${_stats!['programmers'] ?? 0}'],
                ['Total Posts', '${_stats!['posts'] ?? 0}'],
                ['Pending Posts', '${_stats!['pendingPosts'] ?? 0}'],
                ['Verified Programmers', '${_stats!['verifiedProgrammers'] ?? 0}'],
                ['Support Messages', '${_stats!['supportMessages'] ?? 0}'],
                ['Unread Messages', '${_stats!['unreadSupportMessages'] ?? 0}'],
              ],
              headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue),
            ),
            if (_finance != null) ...[
              pw.SizedBox(height: DevLinkTokens.spaceXl),
              pw.Text('Agreed amounts', style: const pw.TextStyle(fontSize: DevLinkTokens.fontTitle, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: DevLinkTokens.spaceXs),
              pw.Text(paymentNote, style: const pw.TextStyle(fontSize: DevLinkTokens.fontMicro)),
              pw.SizedBox(height: DevLinkTokens.spaceMd),
              pw.TableHelper.fromTextArray(
                headers: ['Metric', 'Value'],
                data: [
                  ['Agreed in active work', _pdfMoney(_finance!['active']?['value'])],
                  ['Agreed in completed work', _pdfMoney(_finance!['completed']?['value'])],
                  ['Average agreed amount', _pdfMoney(_finance!['averageAgreed'])],
                  ['Cancelled', _pdfMoney(_finance!['cancelled']?['value'])],
                  for (final d in (_finance!['byDomain'] as List? ?? const []))
                    ['${d['domain']}: active / completed', '${_pdfMoney(d['active']?['value'])} / ${_pdfMoney(d['completed']?['value'])}'],
                ],
                headerStyle: const pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue),
              ),
            ],
          ],
        ),
      );

      final pdfBytes = await pdf.save();

      // ✅ نستخدم Printing.sharePdf اللي شغالة على الويب والموبايل
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'DevLink_Statistics_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✅ PDF Ready')),
            backgroundColor: context.dl.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Something went wrong. Try again.')),
            backgroundColor: context.cs.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // The PDF font has no bidi marks, so amounts go in plain.
  static String _pdfMoney(dynamic v) => formatMoney(v as num?).replaceAll(RegExp('[\u2066\u2069]'), '');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = context.cs.surface;
    final cardColor = context.cs.surfaceContainerLowest;
    final textPrimary = context.cs.onSurface;
    final textSecondary = context.cs.onSurfaceVariant;
    final borderColor = context.cs.outlineVariant;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: DevLinkTokens.elevationNone,
        leading: IconButton(
          tooltip: tr('Back'),
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(DevLinkTokens.spaceXs),
              decoration: BoxDecoration(
                color: context.cs.tertiary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
              ),
              child: Icon(Icons.insights_rounded, color: context.cs.tertiary, size: DevLinkTokens.iconSm),
            ),
            const SizedBox(width: DevLinkTokens.spaceSm),
            Text(tr('Statistics'), style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontTitle)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: DevLinkTokens.spaceMd),
            child: _isExporting
                ? const Center(child: Padding(padding: EdgeInsets.all(DevLinkTokens.spaceMd), child: CircularProgressIndicator()))
                : TextButton.icon(
                    onPressed: _exportPdf,
                    icon: Icon(Icons.picture_as_pdf_rounded, color: context.cs.error, size: DevLinkTokens.iconMd),
                    label: Text(tr('Export PDF'), style: TextStyle(color: context.cs.error, fontWeight: FontWeight.w700)),
                  ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: _isLoading
              ? const DLSkeletonPage()
              : _stats == null
                  ? Center(child: Text(tr('Failed to load statistics'), style: TextStyle(color: textSecondary)))
                  : DLGridBackdrop(
                      child: SingleChildScrollView(
                      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ✅ تنبيه الخصوصية
                          Container(
                            margin: const EdgeInsets.only(bottom: DevLinkTokens.spaceLg),
                            padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
                            decoration: BoxDecoration(
                              color: context.cs.error.withValues(alpha: isDark ? 0.10 : 0.05),
                              borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                              border: Border.all(color: context.cs.error.withValues(alpha: 0.3), width: 1.2),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.lock_rounded, color: context.cs.error, size: DevLinkTokens.iconMd),
                                const SizedBox(width: DevLinkTokens.spaceMd),
                                Expanded(
                                  child: Text(
                                    tr('Confidential: This data is private for the admin only. Please do not share it with anyone.'),
                                    style: TextStyle(fontSize: DevLinkTokens.fontCaption, fontWeight: FontWeight.w700, color: context.cs.error),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // ✅ إحصائيات سريعة
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth > 800;

                              final cardWidth = isWide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2;

                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  SizedBox(
                                      width: cardWidth,
                                      child: _statCard('Total Users', '${_stats!['totalUsers'] ?? 0}', Icons.people_alt_rounded, context.cs.primary,
                                          cardColor, textPrimary, textSecondary, borderColor)),
                                  SizedBox(
                                      width: cardWidth,
                                      child: _statCard('Customers', '${_stats!['customers'] ?? 0}', Icons.person_rounded, context.dl.success,
                                          cardColor, textPrimary, textSecondary, borderColor)),
                                  SizedBox(
                                      width: cardWidth,
                                      child: _statCard('Programmers', '${_stats!['programmers'] ?? 0}', Icons.code_rounded, context.cs.primary,
                                          cardColor, textPrimary, textSecondary, borderColor)),
                                  SizedBox(
                                      width: cardWidth,
                                      child: _statCard('Posts', '${_stats!['posts'] ?? 0}', Icons.article_rounded, context.dl.warning, cardColor,
                                          textPrimary, textSecondary, borderColor)),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: DevLinkTokens.spaceLg),

                          // ✅ الرسوم البيانية
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth > 800;

                              if (isWide) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: _buildPieChartCard(cardColor, textPrimary, textSecondary, borderColor)),
                                    const SizedBox(width: DevLinkTokens.spaceLg),
                                    Expanded(child: _buildPlatformCard()),
                                  ],
                                );
                              }

                              return Column(
                                children: [
                                  _buildPieChartCard(cardColor, textPrimary, textSecondary, borderColor),
                                  const SizedBox(height: DevLinkTokens.spaceLg),
                                  _buildPlatformCard(),
                                ],
                              );
                            },
                          ),
                          if (_finance != null) ...[
                            const SizedBox(height: DevLinkTokens.space2xl),
                            DLFinanceOverview(data: _finance!),
                          ],
                          if (_health != null) ...[
                            const SizedBox(height: DevLinkTokens.space2xl),
                            DLSystemHealth(data: _health!, onRefresh: _refreshHealth),
                          ],
                        ],
                      ),
                    )),
        ),
      ),
    );
  }

  Widget _statCard(
      String title, String value, IconData icon, Color color, Color cardColor, Color textPrimary, Color textSecondary, Color borderColor) {
    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(DevLinkTokens.spaceSm),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd)),
            child: Icon(icon, color: color, size: DevLinkTokens.iconMd),
          ),
          const SizedBox(height: DevLinkTokens.spaceMd),
          Text(
            value,
            style: TextStyle(fontSize: DevLinkTokens.fontTitleLarge, fontWeight: FontWeight.w700, color: textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: DevLinkTokens.space2xs),
          Text(
            tr(title),
            style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w600, color: textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // Figures the statistics endpoint returns that had no place on screen.
  Widget _buildPlatformCard() {
    String n(String k) => '${_stats![k] ?? 0}';
    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Platform'), style: context.tt.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        DLSummaryRow(tr('Pending Posts'), n('pendingPosts')),
        const DLDashedDivider(),
        DLSummaryRow(tr('Verified Programmers'), n('verifiedProgrammers')),
        const DLDashedDivider(),
        DLSummaryRow(tr('Support Messages'), n('supportMessages')),
        const DLDashedDivider(),
        DLSummaryRow(tr('Unread Messages'), n('unreadSupportMessages')),
      ]),
    );
  }

  Widget _buildPieChartCard(Color cardColor, Color textPrimary, Color textSecondary, Color borderColor) {
    final customers = (_stats!['customers'] ?? 0).toDouble();
    final programmers = (_stats!['programmers'] ?? 0).toDouble();

    return Container(
      padding: const EdgeInsets.all(DevLinkTokens.spaceLg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('User distribution'), style: TextStyle(fontSize: DevLinkTokens.fontBody, fontWeight: FontWeight.w700, color: textPrimary)),
          const SizedBox(height: DevLinkTokens.spaceLg),
          AspectRatio(
            aspectRatio: 1.5,
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: customers,
                    title: tr('Customers'),
                    color: context.dl.success,
                    radius: 60,
                    titleStyle: TextStyle(color: context.cs.onPrimary, fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontMicro),
                  ),
                  PieChartSectionData(
                    value: programmers,
                    title: tr('Programmers'),
                    color: context.cs.primary,
                    radius: 60,
                    titleStyle: TextStyle(color: context.cs.onPrimary, fontWeight: FontWeight.w700, fontSize: DevLinkTokens.fontMicro),
                  ),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: DevLinkTokens.spaceLg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem(tr('Customers'), context.dl.success, textSecondary),
              const SizedBox(width: DevLinkTokens.spaceLg),
              _legendItem(tr('Programmers'), context.cs.primary, textSecondary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: DevLinkTokens.spaceXs),
        Text(label, style: TextStyle(fontSize: DevLinkTokens.fontMicro, fontWeight: FontWeight.w700, color: textColor)),
      ],
    );
  }
}

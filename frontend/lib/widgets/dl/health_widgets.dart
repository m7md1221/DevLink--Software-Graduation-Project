import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/devlink_tokens.dart';
import '../../theme/dl_context.dart';
import 'engagement_widgets.dart' show DLCard;

// The admin's system health view (proposal: "comprehensive system monitoring"). Counts and timings only.

num _num(Map? m, String key) => (m?[key] as num?) ?? 0;

/// "5 h 12 min", "3 days" and so on, from whole minutes.
String uptimeLabel(num minutes) {
  final m = minutes.toInt();
  if (m < 60) return trf('{n} min', {'n': m});
  if (m < 24 * 60) return trf('{h} h {m} min', {'h': m ~/ 60, 'm': m % 60});
  final days = m ~/ (24 * 60);
  return days == 1 ? tr('1 day') : trf('{n} days', {'n': days});
}

class _HealthTile extends StatelessWidget {
  final String label, value, detail;
  final IconData icon;
  final bool? good;
  const _HealthTile(this.label, this.value, this.detail, this.icon, {this.good});

  @override
  Widget build(BuildContext context) {
    final colour = good == null ? context.cs.primary : (good! ? context.dl.success : context.cs.error);
    return DLCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: colour, size: DevLinkTokens.iconMd),
        const SizedBox(height: DevLinkTokens.spaceSm),
        Text(value, style: context.tt.titleLarge?.copyWith(color: good == false ? context.cs.error : null), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: DevLinkTokens.space2xs),
        Text(label, style: context.tt.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(detail, style: context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

/// System health for admins: API and database, live connections, sessions, email, AI, and the security
/// log's last 24 hours. [onRefresh] checks again.
class DLSystemHealth extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback? onRefresh;
  const DLSystemHealth({super.key, required this.data, this.onRefresh});

  Widget _grid(List<Widget> tiles) => LayoutBuilder(builder: (context, c) {
        final perRow = c.maxWidth > 800 ? 4 : 2;
        final w = (c.maxWidth - DevLinkTokens.spaceMd * (perRow - 1)) / perRow;
        return Wrap(
          spacing: DevLinkTokens.spaceMd,
          runSpacing: DevLinkTokens.spaceMd,
          children: [for (final t in tiles) SizedBox(width: w, child: t)],
        );
      });

  @override
  Widget build(BuildContext context) {
    final api = data['api'] as Map?, db = data['database'] as Map?, sessions = data['sessions'] as Map?;
    final security = data['security24h'] as Map?, accounts = data['accounts'] as Map?;
    final dbOk = db?['ok'] == true;
    final aiOn = (data['ai'] as Map?)?['configured'] == true;
    final email = data['email'] as Map?;
    final waiting = _num(email, 'waiting');
    final (emailText, emailDetail) = switch (email?['status']) {
      'working' => (tr('Working'), waiting == 0 ? tr('Nothing waiting') : trf('{n} waiting to be sent', {'n': waiting})),
      'notConfigured' => (tr('Not configured'), tr('No mail server is set, so codes cannot be sent')),
      _ => (tr('Failing'), tr('The mail server does not accept our emails')),
    };
    final muted = context.tt.bodySmall?.copyWith(color: context.cs.onSurfaceVariant);

    final now = [
      _HealthTile(tr('API'), tr('Up'), trf('Running for {time}', {'time': uptimeLabel(_num(api, 'uptimeMinutes'))}), Icons.dns_rounded, good: true),
      _HealthTile(tr('Database'), dbOk ? tr('Up') : tr('Down'), dbOk ? trf('Answered in {ms} ms', {'ms': _num(db, 'ms')}) : tr('Not reachable'),
          Icons.storage_rounded, good: dbOk),
      _HealthTile(tr('Open live pages'), '${_num(data['live'] as Map?, 'connections')}', tr('Pages receiving live updates now'), Icons.bolt_rounded),
      _HealthTile(tr('Sessions not expired'), '${_num(sessions, 'active')}',
          trf('Web {web} · app {app}', {'web': _num(sessions, 'web'), 'app': _num(sessions, 'mobile')}), Icons.devices_rounded),
      _HealthTile(tr('Email'), emailText, emailDetail, Icons.mail_outline_rounded, good: email?['status'] == 'working'),
      _HealthTile(tr('AI assistant'), aiOn ? tr('On') : tr('Off'), aiOn ? tr('A key is configured') : tr('No key: AI buttons stay hidden'),
          Icons.auto_awesome_rounded),
    ];

    final failed = _num(security, 'failedLogins'), reuse = _num(security, 'tokenReuse');
    final day = [
      _HealthTile(tr('Failed sign-ins'), '$failed', trf('Lockouts: {n}', {'n': _num(security, 'lockouts')}), Icons.lock_outline_rounded),
      _HealthTile(tr('Session token reuse'), '$reuse', tr('Each one ended a session'), Icons.gpp_maybe_outlined, good: reuse == 0),
      _HealthTile(tr('Blocked requests'), '${_num(security, 'rateLimited') + _num(security, 'csrfRejected')}',
          trf('Rate limits {r} · CSRF {c}', {'r': _num(security, 'rateLimited'), 'c': _num(security, 'csrfRejected')}), Icons.shield_outlined),
      _HealthTile(tr('Accounts'), '${_num(accounts, 'lockedNow')}',
          trf('Locked now · {n} suspended', {'n': _num(accounts, 'suspended')}), Icons.person_off_outlined),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(tr('System health'), style: context.tt.titleLarge)),
        if (onRefresh != null) TextButton.icon(onPressed: onRefresh, icon: const Icon(Icons.refresh_rounded), label: Text(tr('Check again'))),
      ]),
      Text(tr('Counts only. No names, emails or addresses are shown here.'), style: muted),
      const SizedBox(height: DevLinkTokens.spaceMd),
      _grid(now),
      if (security != null) ...[
        const SizedBox(height: DevLinkTokens.spaceLg),
        Text(tr('Security, last 24 hours'), style: context.tt.titleMedium),
        const SizedBox(height: DevLinkTokens.spaceSm),
        _grid(day),
      ],
    ]);
  }
}

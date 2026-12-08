import '../../l10n/language.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/session_manager.dart';
import '../Customer/contact_support_page.dart';
import '../Customer/customer_support_messages_page.dart';
import 'welcome_page.dart';
import '../../theme/devlink_tokens.dart';

/// Shown when the account is suspended (M2_AUTH_DESIGN §7.4, F11). The API then
/// allows only the suspension notice, support and sign-out, so this screen offers
/// exactly those.
class AccountSuspendedPage extends StatefulWidget {
  const AccountSuspendedPage({super.key});

  @override
  State<AccountSuspendedPage> createState() => _AccountSuspendedPageState();
}

class _AccountSuspendedPageState extends State<AccountSuspendedPage> {
  bool _loading = true;
  String? _reason;
  int? _userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = await ApiService.me();
    final storedId = await SessionManager.getUserId();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _reason = me.data?['suspendedReason'] as String?;
      _userId = (me.data?['userId'] as int?) ?? storedId;
    });
  }

  Future<void> _signOut() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomePage()),
      (route) => false,
    );
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final userId = _userId;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(DevLinkTokens.spaceXl),
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(Icons.block_rounded, size: DevLinkTokens.iconHero, color: scheme.error),
                            const SizedBox(height: DevLinkTokens.spaceLg),
                            Text(
                              tr('Your account is suspended'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: DevLinkTokens.spaceMd),
                            Text(
                              tr('While it is suspended you can contact support or sign out. '
                              'Everything else in DevLink is unavailable.'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                            if (_reason != null && _reason!.trim().isNotEmpty) ...[
                              const SizedBox(height: DevLinkTokens.spaceLg),
                              Container(
                                padding: const EdgeInsets.all(DevLinkTokens.spaceMd),
                                decoration: BoxDecoration(
                                  color: scheme.errorContainer,
                                  borderRadius: BorderRadius.circular(DevLinkTokens.radiusMd),
                                ),
                                child: Text(
                                  trf('Reason: {reason}', {'reason': _reason!.trim()}),
                                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onErrorContainer),
                                ),
                              ),
                            ],
                            const SizedBox(height: DevLinkTokens.spaceXl),
                            if (userId != null) ...[
                              FilledButton.icon(
                                onPressed: () => _open(ContactSupportPage(userId: userId)),
                                icon: const Icon(Icons.support_agent_rounded),
                                label: Text(tr('Contact support')),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceSm),
                              OutlinedButton.icon(
                                onPressed: () => _open(CustomerSupportMessagesPage(userId: userId)),
                                icon: const Icon(Icons.forum_outlined),
                                label: Text(tr('My support conversations')),
                              ),
                              const SizedBox(height: DevLinkTokens.spaceSm),
                            ],
                            TextButton.icon(
                              onPressed: _signOut,
                              icon: const Icon(Icons.logout_rounded),
                              label: Text(tr('Sign out')),
                            ),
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
}

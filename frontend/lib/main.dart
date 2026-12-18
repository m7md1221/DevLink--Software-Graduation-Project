import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'l10n/language.dart';
import 'theme/app_theme.dart';
import 'theme/theme_manager.dart';
import 'pages/Common/about_page.dart';
import 'pages/Common/account_suspended_page.dart';
import 'pages/Common/app_start_page.dart';
import 'pages/Common/welcome_page.dart';
import 'services/auth_http.dart' show AuthHttp;
import 'widgets/motion/dl_feedback.dart';
import 'services/session_manager.dart';

final ThemeManager themeManager = ThemeManager();

/// Lets the auth layer leave any screen when the session ends or the account is
/// suspended (M2.12, F5).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

bool _showingSuspended = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Scroll reveals start within a tenth of a second of coming into view (the default waits half a second).
  VisibilityDetectorController.instance.updateInterval = const Duration(milliseconds: 100);
  await themeManager.loadTheme();
  await languageManager.load();
  _wireSessionEvents();
  runApp(const DevLinkApp());
}

void _wireSessionEvents() {
  AuthHttp.instance.onSessionEnded = (message) async {
    await SessionManager.clear();
    _showingSuspended = false;
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomePage()),
      (route) => false,
    );
    scaffoldMessengerKey.currentState
      ?..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  };

  AuthHttp.instance.onSuspended = () {
    if (_showingSuspended) return;
    _showingSuspended = true;
    navigatorKey.currentState
        ?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AccountSuspendedPage()),
          (route) => false,
        )
        .whenComplete(() => _showingSuspended = false);
  };
}

// كلاس بيمنع السكرول بار من إنه يظهر نهائياً
class NoScrollbarBehavior extends ScrollBehavior {
  const NoScrollbarBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    return child; // هنا بنمنع الشريط
  }

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    return child; // نمنع تأثير الـ Glow كمان
  }
}

Route<void> _startRoute(String? name) => name == AboutPage.route
    // Public and signed-out friendly, so it skips the session restore of the start page.
    ? MaterialPageRoute(settings: const RouteSettings(name: AboutPage.route), builder: (_) => const AboutPage())
    : MaterialPageRoute(
        settings: RouteSettings(name: name == '/admin' ? '/admin' : '/'),
        builder: (_) => AppStartPage(staffSignIn: name == '/admin'),
      );

class DevLinkApp extends StatefulWidget {
  const DevLinkApp({super.key});

  @override
  State<DevLinkApp> createState() => _DevLinkAppState();
}

class _DevLinkAppState extends State<DevLinkApp> {
  @override
  void initState() {
    super.initState();
    themeManager.addListener(_onThemeChanged);
    languageManager.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    themeManager.removeListener(_onThemeChanged);
    languageManager.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  // Every screen builds its text with tr(), so every element is rebuilt; the navigation stack stays as it is.
  void _onLanguageChanged() {
    if (!mounted) return;
    setState(() {});
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: const NoScrollbarBehavior(),
      child: MaterialApp(
        title: 'DevLink',
        // A themed backdrop under every route, so the moment between two pages never flashes white.
        // On Android the status and navigation bar icons follow the app theme, not the phone's,
        // so they stay readable on the dark pages that draw their own header (no AppBar).
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Directionality(
            textDirection: languageManager.direction,
            // Our messenger, inside the app's: every Scaffold reports to the nearest one, so all toasts slide in.
            child: DLScaffoldMessenger(
              key: scaffoldMessengerKey,
              child: ColoredBox(color: Theme.of(context).colorScheme.surface, child: child),
            ),
          ),
        ),
        debugShowCheckedModeBanner: false,
        // Material's own labels (date picker, Paste, tooltips) follow the app language, not the browser's.
        locale: Locale(languageManager.code),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        navigatorKey: navigatorKey,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeManager.themeMode,
        // /admin is the staff sign-in and /about the About page; every other address starts at the normal start page.
        onGenerateInitialRoutes: (name) => [_startRoute(name)],
        onGenerateRoute: (settings) => _startRoute(settings.name),
      ),
    );
  }
}

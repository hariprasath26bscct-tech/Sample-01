import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/event_details_screen.dart';
import 'screens/main_shell.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

class AppNavigation {
  static final navigatorKey = GlobalKey<NavigatorState>();

  static void openEvent(int eventId) {
    navigatorKey.currentState?.pushNamed('/details', arguments: eventId);
  }
}

class NotifydeskApp extends StatefulWidget {
  const NotifydeskApp({super.key, this.initialEventId});

  final int? initialEventId;

  @override
  State<NotifydeskApp> createState() => _NotifydeskAppState();
}

class _NotifydeskAppState extends State<NotifydeskApp> {
  Locale _locale = const Locale('en');
  double _textScale = 1;
  bool _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.onEventOpened = AppNavigation.openEvent;
    _loadSettings();
    if (widget.initialEventId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppNavigation.openEvent(widget.initialEventId!);
      });
    }
  }

  Future<void> _loadSettings() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _locale = Locale(preferences.getString('language') ?? 'en');
      _textScale = preferences.getDouble('text_scale') ?? 1;
      _settingsLoaded = true;
    });
  }

  Future<void> _setLanguage(String language) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('language', language);
    if (mounted) setState(() => _locale = Locale(language));
  }

  Future<void> _setTextScale(double scale) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble('text_scale', scale);
    if (mounted) setState(() => _textScale = scale);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: AppNavigation.navigatorKey,
      title: 'Notifydesk',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(
              media.textScaler.scale(1) * _textScale,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _settingsLoaded
          ? MainShell(
              locale: _locale,
              textScale: _textScale,
              onLanguageChanged: _setLanguage,
              onTextScaleChanged: _setTextScale,
            )
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
      onGenerateRoute: (settings) {
        if (settings.name == '/details') {
          final id = settings.arguments as int;
          return MaterialPageRoute<void>(
            builder: (_) => EventDetailsScreen(eventId: id, onChanged: () {}),
          );
        }
        return null;
      },
    );
  }
}

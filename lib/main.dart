import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/providers/prayer_times_provider.dart';
import 'core/l10n/app_strings.dart';
import 'core/services/deeds_service.dart';
import 'core/services/remote_config_service.dart';
import 'core/services/settings_service.dart';
import 'core/themes/app_theme.dart';
import 'firebase_options.dart';
import 'presentation/pages/about_us_page.dart';
import 'presentation/pages/allah_names_page.dart';
import 'presentation/pages/amal_namah_dashboard.dart';
import 'presentation/pages/bookmarks_page.dart';
import 'presentation/pages/bukhari_hadith_page.dart';
import 'presentation/pages/darood_page.dart';
import 'presentation/pages/dua_page.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/pages/islamic_calendar_page.dart';
import 'presentation/pages/library_list_page.dart';
import 'presentation/pages/more_options_page.dart';
import 'presentation/pages/namaz_times_page.dart';
import 'presentation/pages/niyat_list_page.dart';
import 'presentation/pages/presentation/book_details_page.dart';
import 'presentation/pages/qibla_page.dart';
import 'presentation/pages/quran_dictionary_page.dart';
import 'presentation/pages/settings_page.dart';
import 'presentation/pages/azan_alarms_page.dart';
import 'presentation/pages/surah_detail_page.dart';
import 'presentation/pages/surah_list_page.dart';
import 'presentation/pages/tasbeeh_page.dart';

final routeObserver = RouteObserver<PageRoute<dynamic>>();

const routeFeatures = {
  '/surahList': 'quran',
  '/surahDetail': 'quran',
  '/dictionary': 'dictionary',
  '/bookmarks': 'bookmarks',
  '/tasbeeh': 'tasbeeh',
  '/qibla': 'qibla',
  '/calendar': 'calendar',
  '/hadith': 'hadith',
  '/namaz': 'namaz_times',
  '/more': 'more_options',
  '/settings': 'settings',
  '/darood': 'darood',
  '/allahNames': 'allah_names',
  '/niyat': 'niyat',
  '/library': 'library',
  '/bookDetails': 'library',
  '/rabbanaDuas': 'dua',
  '/amalNamah': 'amal_namah',
};

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Islam114App());
}

class Islam114App extends StatefulWidget {
  const Islam114App({super.key, this.connectRemote = true});

  final bool connectRemote;

  @override
  State<Islam114App> createState() => _Islam114AppState();
}

class _Islam114AppState extends State<Islam114App> {
  final _settings = SettingsService();
  final _remote = RemoteConfigService();
  bool _updateRequired = false;
  int _versionRequest = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_settings.loadSettings());
    if (widget.connectRemote) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_connectRemote());
      });
    }
  }

  Future<void> _connectRemote() async {
    try {
      await Firebase.initializeApp(options: currentPlatform);
      if (!mounted) return;
      _remote.addListener(_checkVersion);
      await _remote.initialize();
    } catch (_) {
      // The bundled content and local settings work without Firebase.
    }
  }

  Future<void> _checkVersion() async {
    final request = ++_versionRequest;
    final required = _remote.forceUpdate && !await _remote.isVersionSupported();
    if (mounted && request == _versionRequest && required != _updateRequired) {
      setState(() => _updateRequired = required);
    }
  }

  @override
  void dispose() {
    _remote.removeListener(_checkVersion);
    _remote.dispose();
    _settings.dispose();
    super.dispose();
  }

  Route<void> _route(RouteSettings route) {
    final args = route.arguments;
    final title = (args is Map ? args['title'] : null);
    final feature = routeFeatures[route.name];
    final Widget page;
    if (feature != null && _remote.isFeatureDisabled(feature)) {
      page = const _RouteMessage(
        title: 'Feature unavailable',
        message:
            'This feature is temporarily unavailable. Please try again later.',
      );
    } else {
      page = switch (route.name) {
        '/' || '/home' => const HomePage(),
        '/settings' => const SettingsPage(),
        '/azanAlarms' => const AzanAlarmsPage(),
        '/surahList' => const SurahListPage(),
        '/surahDetail' => const SurahDetailPage(),
        '/bookmarks' => const BookmarksPage(),
        '/tasbeeh' => const TasbeehPage(),
        '/namaz' => const NamazTimesPage(),
        '/dictionary' => const QuranDictionaryPage(),
        '/calendar' => const IslamicCalendarPage(),
        '/more' => const MoreOptionsPage(),
        '/hadith' => const BukhariHadithPage(),
        '/qibla' => const QiblaPage(),
        '/niyat' => const NiyatListPage(),
        '/library' => const LibraryListPage(),
        '/bookDetails' => BookDetailsPage(
          chapterId: args is Map ? args['chapterId']?.toString() : null,
        ),
        '/about' => const AboutUsPage(),
        '/darood' => const DaroodPage(),
        '/allahNames' => Builder(
          builder: (context) => AllahNamesPage(
            language: context.watch<SettingsService>().selectedLanguage,
          ),
        ),
        '/rabbanaDuas' => Builder(
          builder: (context) => DuaPage(
            language: context.watch<SettingsService>().selectedLanguage,
            title: title is String ? title : 'Rabbana duas',
          ),
        ),
        '/amalNamah' => const AmalNamahDashboard(),
        _ => const _RouteMessage(
          title: 'Page unavailable',
          message: 'Return to Home to find this feature.',
        ),
      };
    }
    // Retain the incoming arguments for screens using ModalRoute.settings.
    return MaterialPageRoute<void>(settings: route, builder: (_) => page);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider.value(value: _remote),
        ChangeNotifierProvider(create: (_) => PrayerTimesProvider()),
        ChangeNotifierProvider(create: (_) => DeedsService()),
      ],
      child: ListenableBuilder(
        listenable: _remote,
        builder: (context, _) {
          final (mode, accent, motionOff, language) = context.select(
            (SettingsService value) => (
              value.themeMode,
              value.accent,
              value.reduceMotion,
              value.selectedLanguage,
            ),
          );
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Islam114',
            locale: Locale(switch (language) {
              'assamese' => 'as',
              'bengali' => 'bn',
              'hindi' => 'hi',
              'arabic' => 'ar',
              _ => 'en',
            }),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [
              Locale('en'),
              Locale('as'),
              Locale('bn'),
              Locale('hi'),
              Locale('ar'),
            ],
            theme: AppTheme.forMode(Brightness.light, accent),
            darkTheme: AppTheme.forMode(Brightness.dark, accent),
            themeMode: mode,
            themeAnimationDuration: motionOff
                ? Duration.zero
                : const Duration(milliseconds: 180),
            onGenerateRoute: _route,
            navigatorObservers: [routeObserver],
            builder: (context, child) {
              if (motionOff) {
                child = MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(disableAnimations: true),
                  child: child!,
                );
              }
              if (_remote.maintenanceMode || _updateRequired) {
                return _RouteMessage(
                  title: _remote.maintenanceMode
                      ? 'Maintenance'
                      : 'Update required',
                  message: _remote.maintenanceMode
                      ? _remote.maintenanceMessage
                      : _remote.forceUpdateMessage,
                );
              }
              if (_remote.bannerEnabled &&
                  _remote.bannerMessage.trim().isNotEmpty) {
                return Column(
                  children: [
                    Material(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_remote.bannerMessage),
                        ),
                      ),
                    ),
                    Expanded(child: child!),
                  ],
                );
              }
              return child!;
            },
          );
        },
      ),
    );
  }
}

class _RouteMessage extends StatelessWidget {
  const _RouteMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: AppText(title)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppText(message, textAlign: TextAlign.center),
      ),
    ),
  );
}

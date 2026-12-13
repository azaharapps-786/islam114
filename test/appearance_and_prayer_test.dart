import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam114/core/enums/calculation_method.dart';
import 'package:islam114/core/providers/prayer_times_provider.dart';
import 'package:islam114/core/services/settings_service.dart';
import 'package:islam114/core/themes/app_theme.dart';
import 'package:islam114/data/models/prayer_times_model.dart';
import 'package:islam114/presentation/pages/namaz_times_page.dart';
import 'package:islam114/presentation/pages/settings_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AfternoonTimetable extends PrayerTimesProvider {
  @override
  Future<void> initialize(CalculationMethod method) async {}

  @override
  List<PrayerTime> get prayerTimes => [
    PrayerTime(name: 'Maghrib', time: '18:30'),
  ];

  @override
  PrayerTime? get nextPrayer => prayerTimes.first;
}

void main() {
  testWidgets(
    'Assamese prayer rows follow the app switch even if the phone uses 24 hours',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'selected_language_key': 'assamese',
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(850, 1500);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final settings = SettingsService();
      final prayer = _AfternoonTimetable();
      addTearDown(settings.dispose);
      addTearDown(prayer.dispose);
      await settings.loadSettings();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider<PrayerTimesProvider>.value(value: prayer),
          ],
          child: MaterialApp(
            locale: const Locale('as'),
            supportedLocales: const [Locale('as')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
            home: const SettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          SwitchListTile,
          'নামাজৰ সময় ২৪ ঘণ্টা পদ্ধতিত দেখুৱাওক',
        ),
      );
      await tester.pumpAndSettle();
      expect(settings.prayer24Hour, isFalse);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(builder: (_) => const NamazTimesPage()),
          );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(NamazTimesPage));
      final loc = MaterialLocalizations.of(context);
      final period = loc.postMeridiemAbbreviation;
      expect(find.textContaining(period), findsWidgets);
      final sample =
          '${loc.formatDecimal(6)}:${loc.formatMinute(const TimeOfDay(hour: 18, minute: 30))} $period';
      expect(find.text(sample), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getBool('prayer_24_hour'),
        isFalse,
      );
    },
  );

  test('Monochrome uses black card borders in light and white in dark', () {
    for (final (brightness, ink) in [
      (Brightness.light, Colors.black),
      (Brightness.dark, Colors.white),
    ]) {
      final theme = AppTheme.forMode(brightness, AppTheme.monochrome);
      expect(theme.colorScheme.onSurface, ink);
      expect(
        (theme.cardTheme.shape as RoundedRectangleBorder).side,
        BorderSide(color: ink, width: 1.5),
      );
    }
  });
}

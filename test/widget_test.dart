import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hijri/hijri_calendar.dart';

import 'package:islam114/core/services/deeds_service.dart';
import 'package:islam114/main.dart';
import 'package:islam114/data/services/islamic_event_provider.dart';
import 'package:islam114/presentation/pages/presentation/book_details_page.dart';

Future<void> openPage(WidgetTester tester, String route) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  navigator.pushNamed(route);
  await tester.pumpAndSettle();
}

Brightness appBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'System tracks phone brightness and manual Dark survives restart',
    (tester) async {
      final platform = tester.binding.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(const Islam114App(connectRemote: false));
      await tester.pumpAndSettle();
      expect(appBrightness(tester), Brightness.light);

      platform.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(appBrightness(tester), Brightness.dark);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('System default'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();
      platform.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(appBrightness(tester), Brightness.dark);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const Islam114App(connectRemote: false));
      await tester.pumpAndSettle();
      expect(appBrightness(tester), Brightness.dark);
    },
  );

  testWidgets(
    'Assamese updates Settings, Material localization and Home immediately',
    (tester) async {
      await tester.pumpWidget(const Islam114App(connectRemote: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('English'));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('অসমীয়া').last);
      await tester.pumpAndSettle();
      final settings = tester.element(find.byType(Scaffold).last);
      expect(Localizations.localeOf(settings).languageCode, 'as');
      expect(find.text('ছেটিংছ'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.byTooltip('ছেটিংছ'), findsOneWidget);
      expect(find.text('মুখ্য পৃষ্ঠা'), findsWidgets);
    },
  );

  testWidgets('Darood remembers one visible section and the in-page language', (
    tester,
  ) async {
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/darood');
    final arabic = find.widgetWithText(FilterChip, 'Arabic text');
    final translation = find.widgetWithText(FilterChip, 'Translation');
    if (tester.widget<FilterChip>(arabic).selected) {
      await tester.tap(arabic);
      await tester.pumpAndSettle();
    }
    final transliteration = find.widgetWithText(FilterChip, 'Transliteration');
    if (tester.widget<FilterChip>(transliteration).selected) {
      await tester.tap(transliteration);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<FilterChip>(translation).selected, isTrue);
    expect(tester.widget<FilterChip>(translation).onSelected, isNull);
    await tester.tap(find.text('Use app language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('অসমীয়া').last);
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      contains('বৰকত দান কৰক'),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openPage(tester, '/darood');
    expect(find.byType(SelectableText), findsOneWidget);
    expect(find.text('অসমীয়া'), findsOneWidget);
  });

  testWidgets('Qibla opens with the saved north-up bearing', (tester) async {
    SharedPreferences.setMockInitialValues({
      'qibla_location_v2':
          '{"latitude":26.52,"longitude":93.97,"altitude":0,"device":false}',
    });
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/qibla');
    expect(find.text('Using saved location'), findsOneWidget);
    expect(find.textContaining('from true north'), findsOneWidget);
    expect(find.text('Find the direction to the Kaaba'), findsNothing);
  });

  testWidgets('Tasbeeh keeps counts when reopened', (tester) async {
    SharedPreferences.setMockInitialValues({
      'sound_enabled': false,
      'haptic_enabled': false,
    });
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/tasbeeh');
    await tester.tap(find.text('Count'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    final countKey = prefs.getKeys().singleWhere(
      (key) => key.startsWith('count_'),
    );
    expect(prefs.getInt(countKey), 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openPage(tester, '/tasbeeh');
    expect(find.text('1'), findsWidgets);
  });

  test(
    'Journal migrates completed legacy prayers and retains separate statuses',
    () async {
      final date = DateTime(2026, 12, 12, 23, 30);
      SharedPreferences.setMockInitialValues({
        'deeds_data': jsonEncode({
          '2026-12-12': {
            'prayers': {'Fajr': false, 'Zuhr': true},
            'goodDeeds': ['Older entry'],
          },
        }),
      });
      final first = DeedsService();
      await first.ready;
      expect(first.prayer(date, 'Fajr'), isNull);
      expect(first.prayer(date, 'Dhuhr'), PrayerRecord.completed);
      expect(first.legacyNotes(date), ['Older entry']);
      await first.setPrayer(date, 'Dhuhr', null);
      await first.setPrayer(date, 'Fajr', PrayerRecord.excused);
      await first.setPrayer(date, 'Isha', PrayerRecord.missed);
      await first.setNote(date, ' A reflection ');
      first.dispose();
      final second = DeedsService();
      addTearDown(second.dispose);
      await second.ready;
      expect(second.prayer(date, 'Dhuhr'), isNull);
      expect(second.prayer(date, 'Fajr'), PrayerRecord.excused);
      expect(second.prayer(date, 'Isha'), PrayerRecord.missed);
      expect(second.prayer(date, 'Asr'), isNull);
      expect(second.note(date), 'A reflection');
      expect(second.note(DateTime(2026, 12, 13)), isEmpty);
    },
  );

  testWidgets('Daily azan can be paused and resumed with the same clock time', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('islam114/azan_alarms');
    var saved = '[{"id":1,"key":"Fajr","label":"Fajr","minute":330}]';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'save') saved = call.arguments as String;
      if (call.method == 'status') {
        return {'allowed': true, 'notifications': true, 'entries': saved};
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/azanAlarms');
    expect(find.text('05:30'), findsOneWidget);
    await tester.tap(find.byTooltip('Alarm options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause alarm'));
    await tester.pumpAndSettle();
    expect(find.text('05:30 · Paused'), findsOneWidget);
    expect((jsonDecode(saved) as List).single['enabled'], isFalse);
    await tester.tap(find.byTooltip('Alarm options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on alarm'));
    await tester.pumpAndSettle();
    expect(find.text('05:30'), findsOneWidget);
    expect((jsonDecode(saved) as List).single['minute'], 330);
    expect((jsonDecode(saved) as List).single['enabled'], isTrue);
  });

  testWidgets('Assamese calendar opens with localized Gregorian controls', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'selected_language_key': 'assamese',
    });
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/calendar');
    expect(find.text('ইছলামী পঞ্জিকা'), findsOneWidget);
    await tester.tap(find.text('গ্ৰেগৰিয়ান'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('হিজৰী পঞ্জিকালৈ যাওক'), findsOneWidget);
  });

  test('Calendar event dates agree with the Hijri calendar grid', () {
    for (final (year, month, day) in [
      (1447, 9, 1),
      (1448, 1, 10),
      (1449, 12, 10),
    ]) {
      final date = IslamicEventProvider.hijriToGregorian(year, month, day);
      final hijri = HijriCalendar.fromDate(date);
      expect((hijri.hYear, hijri.hMonth, hijri.hDay), (year, month, day));
    }
  });

  testWidgets('Library has a route and its study book', (tester) async {
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/library');
    expect(find.text('The Harmony of Two Books'), findsOneWidget);
  });

  test(
    'Study book includes all chapters and valid topic-index links',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final book = await loadStudyBook();
      final chapters = (book['parts'] as List)
          .expand((part) => part['chapters'] as List)
          .toList();
      expect(chapters, hasLength(20));
      expect(
        chapters.every(
          (chapter) => (chapter['readingNotes'] as List).length == 2,
        ),
        isTrue,
      );
      final index = bookChapter(book, 'index');
      final entries = index!['entries'] as List;
      expect(entries, isNotEmpty);
      for (final entry in entries) {
        expect(bookChapter(book, '${entry['chapter']}'), isNotNull);
      }
      for (final id in [
        'intro',
        'conclusion',
        'glossary',
        'bibliography',
        'about',
      ]) {
        expect(bookChapter(book, id), isNotNull);
      }
    },
  );
}

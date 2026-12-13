import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam114/data/services/quran_dictionary_service.dart';
import 'package:islam114/data/services/quran_repository.dart';
import 'package:islam114/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show openPage;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'Dictionary editions join matching translations after the first entry',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final english = await QuranDictionaryService.loadDictionary('english');
      final assamese = await QuranDictionaryService.loadDictionary('assamese');
      final arabic = await QuranDictionaryService.loadDictionary('arabic');
      for (final index in [1, 100, 1000]) {
        expect(english[index].location, assamese[index].location);
        expect(english[index].verseTranslation, isNotEmpty);
        expect(
          assamese[index].verseTranslation,
          matches(RegExp(r'[\u0980-\u09FF]')),
        );
        expect(
          english[index].verseTranslation,
          isNot(assamese[index].verseTranslation),
        );
        expect(arabic[index].verseTranslation, isEmpty);
        expect(arabic[index].arabicVersePart, isNotEmpty);
      }
    },
  );

  testWidgets('Surah search opens within the loaded reader', (tester) async {
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    final search = find.byTooltip('Search this surah');
    await tester.runAsync(() async {
      await QuranRepository.instance.chapter(
        1,
        'english',
        transliteration: true,
      );
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(
            '/surahDetail',
            arguments: {'surahNumber': 1, 'language': 'english'},
          );
      for (
        var attempt = 0;
        attempt < 40 && search.evaluate().isEmpty;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search this surah'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '2');
    await tester.pumpAndSettle();
    expect(find.text('1:2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Qibla can reuse coordinates already saved by prayer times', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'prayer_times_location_lat': 26.5,
      'prayer_times_location_lng': 94.0,
      'prayer_device_location': false,
    });
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/qibla');
    expect(find.text('Using saved location'), findsOneWidget);
    expect(find.textContaining('from true north'), findsOneWidget);
  });

  testWidgets('About and sources use Assamese', (tester) async {
    SharedPreferences.setMockInitialValues({
      'selected_language_key': 'assamese',
    });
    await tester.pumpWidget(const Islam114App(connectRemote: false));
    await tester.pumpAndSettle();
    await openPage(tester, '/about');
    expect(find.text('উৎস আৰু কৃতজ্ঞতা'), findsOneWidget);
  });
}

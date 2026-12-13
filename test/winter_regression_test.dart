import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam114/core/l10n/app_strings.dart';
import 'package:islam114/core/services/remote_config_service.dart';
import 'package:islam114/core/services/settings_service.dart';
import 'package:islam114/core/themes/app_theme.dart';
import 'package:islam114/presentation/widgets/feature_notice.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Monochrome small icon badges have visible contrast in both modes', () {
    double contrast(Color a, Color b) {
      final first = a.computeLuminance();
      final second = b.computeLuminance();
      return ((first > second ? first : second) + 0.05) /
          ((first > second ? second : first) + 0.05);
    }

    for (final mode in Brightness.values) {
      final scheme = AppTheme.forMode(mode, AppTheme.monochrome).colorScheme;
      expect(
        contrast(scheme.primaryContainer, scheme.onPrimaryContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(scheme.primaryContainer, scheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(scheme.secondaryContainer, scheme.onSecondaryContainer),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets('Translations are safe inside callbacks and lazy builders', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'selected_language_key': 'assamese',
    });
    final settings = SettingsService();
    addTearDown(settings.dispose);
    await settings.loadSettings();
    String? tapped;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (context, box) => ListView.builder(
                itemCount: 1,
                itemBuilder: (context, index) => TextButton(
                  onPressed: () => tapped = context.tr('Settings'),
                  child: Text(context.tr('Settings')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    expect(tapped, 'ছেটিংছ');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Already-open nested feature pages respond to admin changes', (
    tester,
  ) async {
    final config = RemoteConfigService();
    addTearDown(config.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: config,
        child: const MaterialApp(
          home: RemoteFeatureGate(
            feature: 'hadith',
            child: Text('Chapter content'),
          ),
        ),
      ),
    );
    expect(find.text('Chapter content'), findsOneWidget);
    config.applyConfig({
      'disabled_features': {'hadith': true},
      'feature_notices': {'hadith': 'Checking this edition'},
    });
    await tester.pumpAndSettle();
    expect(find.text('Chapter content'), findsNothing);
    expect(find.text('Checking this edition'), findsOneWidget);
    config.applyConfig({});
    await tester.pumpAndSettle();
    expect(find.text('Chapter content'), findsOneWidget);
  });

  test('Damaged preferences do not prevent the app from starting', () async {
    SharedPreferences.setMockInitialValues({
      'prayer_24_hour': 'old invalid value',
    });
    final settings = SettingsService();
    addTearDown(settings.dispose);
    await expectLater(settings.loadSettings(), completes);
    expect(settings.prayer24Hour, isTrue);
  });

  testWidgets('Maintenance expires locally without another network snapshot', (
    tester,
  ) async {
    final config = RemoteConfigService();
    config.applyConfig({
      'maintenance_mode': true,
      'maintenance_until': DateTime.now()
          .add(const Duration(milliseconds: 300))
          .millisecondsSinceEpoch,
      'maintenance_message': 'Upgrade in progress',
    });
    expect(config.maintenanceMode, isTrue);
    // The pure deadline check also protects a phone returning after sleep.
    config.applyConfig({
      'maintenance_mode': true,
      'maintenance_until': DateTime.now()
          .subtract(const Duration(seconds: 1))
          .millisecondsSinceEpoch,
    });
    expect(config.maintenanceMode, isFalse);
    config.dispose();
    await tester.pump();
  });

  test('Maintenance without a deadline does not lock out WINTER users', () {
    final config = RemoteConfigService();
    config.applyConfig({'maintenance_mode': true});
    expect(config.maintenanceMode, isFalse);
    config.dispose();
  });
}

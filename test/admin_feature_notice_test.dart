import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islam114/core/services/remote_config_service.dart';
import 'package:islam114/main.dart';
import 'package:islam114/presentation/pages/home_page.dart';
import 'package:islam114/presentation/pages/qibla_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Remote Qibla switch leaves the red card tappable and shows the custom message',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(850, 1400);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const Islam114App(connectRemote: false));
      await tester.pumpAndSettle();

      final home = tester.element(find.byType(HomePage));
      final config = home.read<RemoteConfigService>();
      final card = find.byKey(const ValueKey('feature-/qibla'));
      const notice = 'We are checking the compass. Try again tomorrow.';
      expect(card, findsOneWidget);
      config.applyConfig({
        'disabled_features': {'qibla': true},
        'feature_notices': {'qibla': notice},
      });
      await tester.pumpAndSettle();

      expect(tester.widget<Card>(card).color, const Color(0xFFFFD6D6));
      final label = find.descendant(of: card, matching: find.text('Qibla'));
      expect(
        tester.widget<Text>(label).style?.decoration,
        TextDecoration.lineThrough,
      );
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(notice), findsOneWidget);
      expect(find.byType(QiblaPage), findsNothing);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      config.applyConfig({
        'disabled_features': {'qibla': false},
      });
      await tester.pumpAndSettle();
      expect(tester.widget<Card>(card).color, isNull);
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.byType(QiblaPage), findsOneWidget);

      config.applyConfig({
        'disabled_features': {'qibla': true},
        'feature_notices': {'qibla': notice},
      });
      await tester.pumpAndSettle();
      expect(find.byType(QiblaPage), findsNothing);
      expect(find.text(notice), findsOneWidget);
    },
  );
}

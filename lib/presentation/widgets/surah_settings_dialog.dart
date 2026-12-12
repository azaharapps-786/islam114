import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../data/services/quran_repository.dart';

class SurahSettingsDialog extends StatelessWidget {
  const SurahSettingsDialog({
    super.key,
    required this.language,
    required this.isTafseerMode,
  });

  final String language;
  final bool isTafseerMode;

  @override
  Widget build(BuildContext context) {
    final service = context.watch<SettingsService>();
    final display = service.getSurahDisplaySettings(language, isTafseerMode);
    void update(SurahDisplaySettings settings) {
      if (isTafseerMode) {
        service.updateTafseerDisplaySettings(language, settings);
      } else {
        service.updateSurahDisplaySettings(language, settings);
      }
    }

    return AlertDialog(
      title: const AppText('Reading settings'),
      scrollable: true,
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const AppText('Arabic text'),
              value: display.showArabic,
              onChanged: (value) => update(display.copyWith(showArabic: value)),
            ),
            if (language != 'arabic')
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const AppText('Translation'),
                subtitle: Text(quranLanguages[language]!),
                value: display.showTranslation,
                onChanged: (value) =>
                    update(display.copyWith(showTranslation: value)),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const AppText('Latin transliteration'),
              value:
                  display.showTransliteration ||
                  display.additionalTransliterations['english'] == true,
              onChanged: (value) => update(
                display.copyWith(
                  showTransliteration: value,
                  additionalTransliterations: {},
                ),
              ),
            ),
            if (isTafseerMode)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const AppText('Tafseer'),
                value: display.showTafseer,
                onChanged: (value) =>
                    update(display.copyWith(showTafseer: value)),
              ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const AppText('Additional translations'),
              children: [
                for (final item in quranLanguages.entries)
                  if (item.key != 'arabic' && item.key != language)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.value),
                      value: display.additionalTranslations[item.key] == true,
                      onChanged: (value) => update(
                        display.copyWith(
                          additionalTranslations: {
                            ...display.additionalTranslations,
                            item.key: value,
                          },
                        ),
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Done'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/prayer_clock.dart';
import '../../core/services/settings_service.dart';
import '../../core/themes/app_theme.dart';
import '../../data/services/quran_repository.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: const AppText('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SettingsSection(
                title: 'Appearance',
                icon: Icons.palette_outlined,
                children: [
                  DropdownButtonFormField<ThemeMode>(
                    key: ValueKey(settings.themeMode),
                    initialValue: settings.themeMode,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: context.tr('Theme')),
                    items: const [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: AppText('System default'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: AppText('Light'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: AppText('Dark'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) settings.updateThemeMode(value);
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final option in AppTheme.accents.entries)
                        ChoiceChip(
                          avatar: CircleAvatar(backgroundColor: option.value),
                          label: AppText(option.key),
                          selected: settings.accent == option.key,
                          onSelected: (_) => settings.setAccent(option.key),
                        ),
                    ],
                  ),
                  SwitchListTile(
                    title: const AppText('Reduce motion'),
                    value: settings.reduceMotion,
                    onChanged: settings.setReduceMotion,
                  ),
                ],
              ),
              _SettingsSection(
                title: 'Language and reading',
                icon: Icons.translate,
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey(settings.selectedLanguage),
                    initialValue: quranLanguage(settings.selectedLanguage),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.tr('App language'),
                    ),
                    items: [
                      for (final item in quranLanguages.entries)
                        DropdownMenuItem(
                          value: item.key,
                          child: Text(item.value),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) settings.setSelectedLanguage(value);
                    },
                  ),
                  const SizedBox(height: 12),
                  const AppText(
                    'Published texts use their available editions.',
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    'Reading text size · {size}%',
                    values: {'size': (settings.fontScale * 100).round()},
                  ),
                  Slider(
                    value: settings.fontScale.clamp(0.8, 1.6),
                    min: 0.8,
                    max: 1.6,
                    divisions: 8,
                    label: '${(settings.fontScale * 100).round()}%',
                    onChanged: settings.updateFontScale,
                  ),
                  SwitchListTile(
                    title: const AppText('Show Arabic in Hadith'),
                    value: settings.showArabic,
                    onChanged: settings.setShowArabic,
                  ),
                ],
              ),
              _SettingsSection(
                title: 'Home and prayer',
                icon: Icons.tune,
                children: [
                  SwitchListTile(
                    title: const AppText('Show reading card on Home'),
                    value: settings.showReadingCard,
                    onChanged: settings.setShowReadingCard,
                  ),
                  SwitchListTile(
                    title: const AppText('Large Tasbeeh button'),
                    value: settings.largeCounter,
                    onChanged: settings.setLargeCounter,
                  ),
                  SwitchListTile(
                    title: const AppText('Use 24-hour prayer times'),
                    subtitle: AppText(
                      'Preview: {time}',
                      values: {
                        'time': formatPrayerTime(
                          context,
                          const TimeOfDay(hour: 18, minute: 30),
                          settings.prayer24Hour,
                        ),
                      },
                    ),
                    value: settings.prayer24Hour,
                    onChanged: settings.setPrayer24Hour,
                  ),
                  ListTile(
                    leading: const Icon(Icons.alarm),
                    title: const AppText('Azan alarms'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, '/azanAlarms'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.children,
  });
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: AppText(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    ),
  );
}

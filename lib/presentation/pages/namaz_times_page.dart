import '../../core/l10n/prayer_clock.dart';
import '../../core/l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums/calculation_method.dart';
import '../../core/providers/prayer_times_provider.dart';
import '../../core/services/settings_service.dart';
import '../widgets/azan_settings_dialog.dart';
import '../widgets/location_dialog.dart';

const _methodLabels = {
  CalculationMethod.ummAlQura: 'Umm al-Qura, Makkah',
  CalculationMethod.muslimWorldLeague: 'Muslim World League',
  CalculationMethod.karachi: 'University of Islamic Sciences, Karachi',
  CalculationMethod.northAmerica: 'Islamic Society of North America',
  CalculationMethod.egyptian: 'Egyptian General Authority of Survey',
  CalculationMethod.tehran: 'University of Tehran',
};

class NamazTimesPage extends StatefulWidget {
  const NamazTimesPage({super.key});

  @override
  State<NamazTimesPage> createState() => _NamazTimesPageState();
}

class _NamazTimesPageState extends State<NamazTimesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PrayerTimesProvider>().initialize(
          context.read<SettingsService>().calculationMethod,
        );
      }
    });
  }

  Future<void> _manualLocation(PrayerTimesProvider provider) async {
    final position = await chooseCoordinates(context);
    if (mounted && position != null) {
      await provider.updateLocation(position.latitude, position.longitude);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PrayerTimesProvider>();
    final settings = context.watch<SettingsService>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = provider.currentDate;

    final times = provider.prayerTimes;
    final next = provider.nextPrayer;

    return Scaffold(
      appBar: AppBar(
        title: const AppText('Prayer times'),
        actions: [
          IconButton(
            tooltip: context.tr('Azan alarms'),
            icon: const Icon(Icons.alarm),
            onPressed: () => Navigator.pushNamed(context, '/azanAlarms'),
          ),
          IconButton(
            tooltip: context.tr('Azan audio settings'),
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const AzanSettingsDialog(),
            ),
          ),
          IconButton(
            tooltip: context.tr('Use 24-hour prayer times'),
            icon: Icon(
              settings.prayer24Hour ? Icons.timelapse : Icons.schedule,
            ),
            onPressed: () => settings.setPrayer24Hour(!settings.prayer24Hour),
          ),
          IconButton(
            tooltip: context.tr('Refresh prayer times'),
            icon: const Icon(Icons.refresh),
            onPressed: provider.currentLocation == null || provider.isLoading
                ? null
                : provider.refreshPrayerTimes,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.locationName.isEmpty
                            ? context.tr('Set a location')
                            : provider.locationName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (provider.timeZoneName.isNotEmpty)
                        Text(
                          provider.timeZoneName,
                          style: theme.textTheme.bodySmall,
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            onPressed: provider.isLoading
                                ? null
                                : provider.refreshRegion,
                            icon: const Icon(Icons.my_location),
                            label: const AppText('Use my location'),
                          ),
                          TextButton(
                            onPressed: provider.isLoading
                                ? null
                                : () => _manualLocation(provider),
                            child: const AppText('Enter coordinates'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (provider.currentLocation != null)
                Row(
                  children: [
                    IconButton(
                      tooltip: context.tr('Previous day'),
                      onPressed: provider.isLoading
                          ? null
                          : () => provider.changeDate(
                              DateTime(date.year, date.month, date.day - 1),
                            ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () async {
                          final day = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: DateTime(1),
                            lastDate: DateTime(9999, 12, 31),
                          );
                          if (day != null && context.mounted) {
                            await provider.changeDate(day);
                          }
                        },
                        child: Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatFullDate(date),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Next day'),
                      onPressed: provider.isLoading
                          ? null
                          : () => provider.changeDate(
                              DateTime(date.year, date.month, date.day + 1),
                            ),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              if (provider.isLoading)
                LinearProgressIndicator(
                  semanticsLabel: context.tr('Loading prayer times'),
                ),
              if (provider.errorMessage case final error?)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: AppText(error, style: TextStyle(color: colors.error)),
                ),
              if (next != null)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: AppText(
                    provider.nextIsTomorrow
                        ? 'Next prayer: {name} at {time} tomorrow'
                        : 'Next prayer: {name} at {time}',
                    values: {
                      'name': context.tr(next.name),
                      'time': formatPrayerApiTime(
                        context,
                        next.time,
                        settings.prayer24Hour,
                      ),
                    },
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              for (final time in times)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Card(
                    child: ListTile(
                      title: AppText(time.name),
                      trailing: Text(
                        formatPrayerApiTime(
                          context,
                          time.time,
                          settings.prayer24Hour,
                        ),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 9),
              Card(
                child: ExpansionTile(
                  title: const AppText('Prayer calculation'),
                  subtitle: Text(_methodLabels[settings.calculationMethod]!),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    DropdownButton<CalculationMethod>(
                      isExpanded: true,
                      value: settings.calculationMethod,
                      onChanged: provider.isLoading
                          ? null
                          : (method) {
                              if (method == null) return;
                              settings.setCalculationMethod(method);
                              provider.changeMethod(method);
                            },
                      items: [
                        for (final entry in _methodLabels.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const AppText('Hanafi Asr calculation'),
                      value: provider.hanafi,
                      onChanged: provider.isLoading
                          ? null
                          : provider.changeSchool,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Times are calculated by AlAdhan for the selected location. For congregational prayer, check your local mosque’s timetable.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

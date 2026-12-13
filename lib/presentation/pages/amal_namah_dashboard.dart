import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/deeds_service.dart';

class AmalNamahDashboard extends StatefulWidget {
  const AmalNamahDashboard({super.key});

  @override
  State<AmalNamahDashboard> createState() => _AmalNamahDashboardState();
}

class _AmalNamahDashboardState extends State<AmalNamahDashboard> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());

  Future<void> _record(String prayer, DeedsService service) async {
    final date = _date;
    final record = await showModalBottomSheet<({PrayerRecord? value})>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppText(prayer, style: Theme.of(context).textTheme.titleLarge),
            for (final status in [...PrayerRecord.values, null])
              ListTile(
                leading: Icon(_icon(status)),
                title: AppText(_label(status)),
                onTap: () => Navigator.pop(context, (value: status)),
              ),
          ],
        ),
      ),
    );
    if (record != null && mounted)
      await service.setPrayer(date, prayer, record.value);
  }

  Future<void> _editNote(DeedsService service) async {
    final date = _date;
    String draft = service.note(date);
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const AppText('Private reflection'),
        content: TextFormField(
          initialValue: draft,
          maxLines: 5,
          maxLength: 1200,
          onChanged: (value) => draft = value,
          decoration: InputDecoration(
            hintText: context.tr('What would you like to remember?'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, draft),
            child: const AppText('Save'),
          ),
        ],
      ),
    );
    if (saved != null && mounted) await service.setNote(date, saved);
  }

  Future<void> _editCount(
    DeedsService service,
    String key,
    String label,
  ) async {
    final date = _date;
    var value = service.counts(date, key);
    final revised = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => AlertDialog(
          title: AppText(label),
          content: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                tooltip: context.tr('Decrease'),
                onPressed: value <= 0 ? null : () => setModal(() => value--),
              ),
              Text('$value', style: Theme.of(context).textTheme.headlineSmall),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: context.tr('Increase'),
                onPressed: value >= 9999 ? null : () => setModal(() => value++),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, value),
              child: const AppText('Save'),
            ),
          ],
        ),
      ),
    );
    if (revised != null && mounted) await service.setCount(date, key, revised);
  }

  String _label(PrayerRecord? status) => switch (status) {
    PrayerRecord.completed => 'Completed',
    PrayerRecord.missed => 'Missed',
    PrayerRecord.excused => 'Excused',
    null => 'Unlogged',
  };

  IconData _icon(PrayerRecord? status) => switch (status) {
    PrayerRecord.completed => Icons.check_circle_outline,
    PrayerRecord.missed => Icons.remove_circle_outline,
    PrayerRecord.excused => Icons.event_busy_outlined,
    null => Icons.radio_button_unchecked,
  };

  @override
  Widget build(BuildContext context) {
    final service = context.watch<DeedsService>();
    final now = DateUtils.dateOnly(DateTime.now());
    final theme = Theme.of(context);
    final done = dailyPrayers
        .where((name) => service.prayer(_date, name) == PrayerRecord.completed)
        .length;
    final recorded = dailyPrayers
        .where((name) => service.prayer(_date, name) != null)
        .length;
    final weekly = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    return Scaffold(
      appBar: AppBar(title: const AppText('Amal Namah')),
      body: !service.loaded
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 670),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: context.tr('Previous day'),
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => setState(
                            () => _date = DateTime(
                              _date.year,
                              _date.month,
                              _date.day - 1,
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: () async {
                              final pick = await showDatePicker(
                                context: context,
                                initialDate: _date,
                                firstDate: DateTime(2000),
                                lastDate: now,
                              );
                              if (mounted && pick != null)
                                setState(() => _date = pick);
                            },
                            child: _date == now
                                ? const AppText('Today')
                                : Text(
                                    MaterialLocalizations.of(context)
                                        .formatMediumDate(_date),
                                  ),
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('Next day'),
                          icon: const Icon(Icons.chevron_right),
                          onPressed: _date == now
                              ? null
                              : () => setState(
                                  () => _date = DateTime(
                                    _date.year,
                                    _date.month,
                                    _date.day + 1,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    Card(
                      color: theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppText(
                              '{count} prayers completed',
                              values: {'count': done},
                              style: theme.textTheme.headlineSmall,
                            ),
                            AppText(
                              '{count} of 5 prayers logged',
                              values: {'count': recorded},
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: recorded / dailyPrayers.length,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (service.storageFailed)
                      const AppText(
                        'Changes could not be saved on this device.',
                      ),
                    const SizedBox(height: 12),
                    Card(
                      child: Column(
                        children: [
                          for (final prayer in dailyPrayers)
                            ListTile(
                              leading: Icon(
                                _icon(service.prayer(_date, prayer)),
                              ),
                              title: AppText(prayer),
                              trailing: AppText(
                                _label(service.prayer(_date, prayer)),
                              ),
                              onTap: () => _record(prayer, service),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Column(
                        children: [
                          for (final (key, label) in [
                            ('quranRecited', 'Read Quran'),
                            ('tahajjud', 'Tahajjud'),
                            ('witr', 'Witr'),
                            ('nafl', 'Other voluntary prayers'),
                          ])
                            SwitchListTile(
                              title: AppText(label),
                              value: service.practice(_date, key),
                              onChanged: (value) =>
                                  service.setPractice(_date, key, value),
                            ),
                          for (final (key, label) in [
                            ('qadaCount', 'Make-up prayers'),
                            ('quranPages', 'Quran pages'),
                            ('daroodCount', 'Darood count'),
                          ])
                            ListTile(
                              title: AppText(label),
                              trailing: Text('${service.counts(_date, key)}'),
                              onTap: () => _editCount(service, key, label),
                            ),
                          ListTile(
                            title: const AppText('Tasbeeh today'),
                            trailing: Text('${service.dhikrCount(_date)}'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        title: const AppText('Private reflection'),
                        subtitle: service.note(_date).isEmpty
                            ? const AppText('Add a note for this day')
                            : Text(service.note(_date)),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _editNote(service),
                      ),
                    ),
                    if (service.legacyNotes(_date).isNotEmpty)
                      ExpansionTile(
                        title: const AppText('Earlier notes'),
                        children: [
                          for (final note in service.legacyNotes(_date))
                            ListTile(title: Text(note)),
                        ],
                      ),
                    ExpansionTile(
                      title: const AppText('Saved journal days'),
                      children: [
                        if (service.recordedDays.isEmpty)
                          const ListTile(title: AppText('No saved days')),
                        for (final day in service.recordedDays)
                          ListTile(
                            title: Text(
                              MaterialLocalizations.of(context)
                                  .formatFullDate(day),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => setState(() => _date = day),
                          ),
                      ],
                    ),
                    ExpansionTile(
                      title: const AppText('Last seven days'),
                      children: [
                        for (final day in weekly)
                          ListTile(
                            onTap: () => setState(() => _date = day),
                            title: Text(
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(day),
                            ),
                            trailing: AppText(
                              '{count} prayers completed',
                              values: {
                                'count': dailyPrayers
                                    .where(
                                      (name) =>
                                          service.prayer(day, name) ==
                                          PrayerRecord.completed,
                                    )
                                    .length,
                              },
                            ),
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

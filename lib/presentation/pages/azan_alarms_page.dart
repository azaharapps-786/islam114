import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/services/settings_service.dart';

import '../../core/l10n/app_strings.dart';

class AzanAlarmsPage extends StatefulWidget {
  const AzanAlarmsPage({super.key});

  @override
  State<AzanAlarmsPage> createState() => _AzanAlarmsPageState();
}

class _AzanAlarmsPageState extends State<AzanAlarmsPage>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('islam114/azan_alarms');
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  List<Map<String, dynamic>> _alarms = [];
  bool _allowed = false;
  bool _notifications = false;
  bool _busy = false;
  bool _loaded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!_supported) return;
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'permissionsChanged') await _refresh();
    });
    _refresh();
  }

  @override
  void dispose() {
    if (_supported) {
      WidgetsBinding.instance.removeObserver(this);
      _channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('status');
      if (!mounted || result == null) return;
      final entries = jsonDecode(result['entries'] as String) as List;
      setState(() {
        _allowed = result['allowed'] == true;
        _notifications = result['notifications'] == true;
        _alarms = entries.cast<Map<String, dynamic>>();
        _loaded = true;
        _error = null;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _loaded = true;
          _error = 'Alarm settings could not be loaded.';
        });
    }
  }

  Future<void> _permission(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
      await _refresh();
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'Open Android settings to change alarm permissions.',
        );
    }
  }

  Future<void> _stopPlayback() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      if (mounted) setState(() => _error = 'Playback could not be stopped.');
    }
  }

  Future<void> _save(List<Map<String, dynamic>> entries) async {
    final minutes = entries
        .where((entry) => entry['enabled'] != false)
        .map((entry) => entry['minute'])
        .toList();
    if (minutes.toSet().length != minutes.length) {
      setState(() => _error = 'An active alarm is already set for this time.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod<void>('save', jsonEncode(entries));
      await _refresh();
    } catch (_) {
      if (mounted)
        setState(
          () => _error = 'Could not save the alarm. Check exact alarm access.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([Map<String, dynamic>? existing]) async {
    final language = context.read<SettingsService>().selectedLanguage;
    final labels = {
      for (final prayer in [
        'Fajr',
        'Dhuhr',
        'Asr',
        'Maghrib',
        'Isha',
        'Azan alarm',
      ])
        prayer: appString(language, prayer),
      'Stop': appString(language, 'Stop'),
    };
    final minute = existing?['minute'] as int?;

    final time = await showTimePicker(
      context: context,
      helpText: appString(language, 'Set alarm time'),
      initialTime: minute == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (!mounted || time == null) return;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const AppText('Name this alarm'),
        children: [
          for (final name in labels.keys.where((name) => name != 'Stop'))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, name),
              child: AppText(name),
            ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    final prayer = selected;
    final usedIds = _alarms.map((item) => item['id']).toSet();
    final id =
        existing?['id'] ??
        List.generate(13, (i) => i + 1).firstWhere((i) => !usedIds.contains(i));
    await _save([
      ..._alarms.where((item) => item['id'] != id),
      {
        'id': id,
        'enabled': existing?['enabled'] != false,
        'minute': time.hour * 60 + time.minute,
        'key': prayer,
        'label': labels[prayer],
        'notificationTitle': labels['Azan alarm'],
        'stopLabel': labels['Stop'],
      },
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final alarms = [..._alarms]
      ..sort((a, b) => (a['minute'] as int).compareTo(b['minute'] as int));
    return Scaffold(
      appBar: AppBar(title: const AppText('Azan alarms')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (!_supported)
                const AppText(
                  'Full background azan alarms are available on Android.',
                )
              else ...[
                const AppText(
                  'Daily alarms use the time you choose. Adjust them when local prayer times change.',
                ),
                const SizedBox(height: 12),
                if (!_loaded) const LinearProgressIndicator(),
                if (_loaded && !_allowed)
                  ListTile(
                    leading: const Icon(Icons.alarm),
                    title: const AppText('Allow exact alarms'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _permission('exactPermission'),
                  ),
                if (_loaded && !_notifications)
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const AppText('Allow alarm notifications'),
                    subtitle: const AppText(
                      'The notification gives you a Stop button.',
                    ),
                    onTap: () => _permission('notificationPermission'),
                  ),
                if (_error case final error?)
                  AppText(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                for (final item in alarms)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          item['enabled'] == false
                              ? Icons.alarm_off
                              : Icons.alarm_on,
                        ),
                        title: AppText(item['key'] as String? ?? 'Azan alarm'),
                        subtitle: AppText(
                          item['enabled'] == false
                              ? '{time} · Paused'
                              : '{time}',
                          values: {
                            'time': MaterialLocalizations.of(context)
                                .formatTimeOfDay(
                                  TimeOfDay(
                                    hour: (item['minute'] as int) ~/ 60,
                                    minute: (item['minute'] as int) % 60,
                                  ),
                                  alwaysUse24HourFormat: context
                                      .watch<SettingsService>()
                                      .prayer24Hour,
                                ),
                          },
                        ),
                        onTap: _busy || !_allowed || !_notifications
                            ? null
                            : () => _edit(item),
                        trailing: PopupMenuButton<String>(
                          tooltip: context.tr('Alarm options'),
                          onSelected: (action) {
                            if (action == 'remove') {
                              _save(
                                _alarms
                                    .where((entry) => entry['id'] != item['id'])
                                    .toList(),
                              );
                            } else {
                              _save([
                                for (final entry in _alarms)
                                  if (entry['id'] == item['id'])
                                    {
                                      ...entry,
                                      'enabled': item['enabled'] == false,
                                    }
                                  else
                                    entry,
                              ]);
                            }
                          },
                          enabled: !_busy,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'toggle',
                              enabled:
                                  item['enabled'] != false ||
                                  (_allowed && _notifications),
                              child: AppText(
                                item['enabled'] == false
                                    ? 'Turn on alarm'
                                    : 'Pause alarm',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'remove',
                              child: AppText('Remove alarm'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed:
                      _busy ||
                          !_allowed ||
                          !_notifications ||
                          alarms.length >= 12
                      ? null
                      : () => _edit(),
                  icon: const Icon(Icons.add_alarm),
                  label: const AppText('Add a daily alarm'),
                ),
                TextButton.icon(
                  onPressed: _loaded ? _stopPlayback : null,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const AppText('Stop playing azan'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

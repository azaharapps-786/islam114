import '../../core/l10n/app_strings.dart';

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';

class TasbeehPage extends StatefulWidget {
  const TasbeehPage({super.key});

  @override
  State<TasbeehPage> createState() => _TasbeehPageState();
}

class _TasbeehPageState extends State<TasbeehPage> {
  static final _dayFormat = DateFormat('yyyy-MM-dd');
  final _counts = <String, int>{};
  String _date = _dayFormat.format(DateTime.now());
  int _goal = 33;
  bool _sound = true;
  bool _haptic = true;
  bool _ready = false;
  bool _storageFailed = false;
  AudioPool? _audio;
  SharedPreferences? _preferences;
  Timer? _clock;
  Future<void> _writes = Future.value();

  int get _total => _counts[_date] ?? 0;

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      final date = _dayFormat.format(DateTime.now());
      if (date != _date) setState(() => _date = date);
    });
  }

  Future<void> _restore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _preferences = preferences;
        _goal = (preferences.getInt('target') ?? 33).clamp(1, 99999);
        _sound = preferences.getBool('sound_enabled') ?? true;
        _haptic = preferences.getBool('haptic_enabled') ?? true;
        for (final key in preferences.getKeys()) {
          if (!key.startsWith('count_')) continue;
          final date = key.substring(6);
          final parsed = DateTime.tryParse(date);
          final count = preferences.get(key);
          if (parsed != null &&
              _dayFormat.format(parsed) == date &&
              count is int &&
              count >= 0) {
            _counts[date] = count;
          }
        }
        _ready = true;
      });
      if (_sound) unawaited(_prepareAudio());
    } catch (_) {
      if (mounted)
        setState(() {
          _storageFailed = true;
          _ready = true;
        });
    }
  }

  void _save(Future<bool>? Function(SharedPreferences prefs) record) {
    final preferences = _preferences;
    if (preferences == null) return;
    _writes = _writes.then((_) async {
      try {
        final saved = await record(preferences);
        if (saved == false && mounted) setState(() => _storageFailed = true);
      } catch (_) {
        if (mounted) setState(() => _storageFailed = true);
      }
    });
  }

  void _changeCount(int Function(int total) change) {
    final date = _dayFormat.format(DateTime.now());
    final total = change(_counts[date] ?? 0);
    if (total < 0) return;
    setState(() {
      _date = date;
      _counts[date] = total;
    });
    _save((prefs) => prefs.setInt('count_$date', total));
  }

  Future<void> _prepareAudio() async {
    if (_audio != null || _preparingAudio) return;
    _preparingAudio = true;
    try {
      final audio = await AudioPool.createFromAsset(
        path: 'sounds/tap_sound.mp3',
        minPlayers: 4,
        maxPlayers: 6,
      );
      if (mounted) {
        _audio = audio;
      } else {
        await audio.dispose();
      }
    } catch (_) {
      // Counting remains available if the device cannot play audio.
    } finally {
      _preparingAudio = false;
    }
  }

  bool _preparingAudio = false;

  Future<void> _playTap() async {
    if (!_sound) return;
    try {
      final audio = _audio;
      if (audio == null) {
        await _prepareAudio();
      } else {
        await audio.start();
      }
    } catch (_) {
      // Audio feedback is optional.
    }
  }

  Future<void> _editGoal() async {
    String input = '$_goal';
    String? error;
    final result = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) {
          void submit() {
            final value = int.tryParse(input.trim());
            if (value == null || value < 1 || value > 99999) {
              update(() => error = 'Enter a goal from 1 to 99,999.');
            } else {
              Navigator.pop(dialog, value);
            }
          }

          return AlertDialog(
            title: const AppText('Daily goal'),
            content: TextFormField(
              initialValue: input,
              autofocus: true,
              keyboardType: TextInputType.number,
              onChanged: (value) => input = value,
              onFieldSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: context.tr('Target count'),
                errorText: error,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const AppText('Cancel'),
              ),
              FilledButton(onPressed: submit, child: const AppText('Save')),
            ],
          );
        },
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _goal = result);
    _save((prefs) => prefs.setInt('target', result));
  }

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const AppText('Reset today’s count?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const AppText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const AppText('Reset'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) _changeCount((_) => 0);
  }

  @override
  void dispose() {
    _clock?.cancel();
    _audio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = (_total / _goal).clamp(0.0, 1.0);
    final days = _counts.entries.where((entry) => entry.key != _date).toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return Scaffold(
      appBar: AppBar(
        title: const AppText('Tasbeeh'),
        actions: [
          IconButton(
            tooltip: context.tr(
              _sound ? 'Mute tap sounds' : 'Enable tap sounds',
            ),
            icon: Icon(
              _sound ? Icons.volume_up_outlined : Icons.volume_off_outlined,
            ),
            onPressed: !_ready
                ? null
                : () {
                    final value = !_sound;
                    setState(() => _sound = value);
                    _save((prefs) => prefs.setBool('sound_enabled', value));
                    if (value) unawaited(_prepareAudio());
                  },
          ),
          IconButton(
            tooltip: context.tr(
              _haptic ? 'Disable tap vibration' : 'Enable tap vibration',
            ),
            icon: Icon(
              _haptic ? Icons.vibration_rounded : Icons.phone_android_rounded,
            ),
            onPressed: !_ready
                ? null
                : () {
                    final value = !_haptic;
                    setState(() => _haptic = value);
                    _save((prefs) => prefs.setBool('haptic_enabled', value));
                  },
          ),
        ],
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppText(
                              'Today’s dhikr',
                              style: theme.textTheme.titleLarge,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: LayoutBuilder(
                                builder: (context, bounds) {
                                  final settings = context
                                      .watch<SettingsService>();
                                  final diameter =
                                      (settings.largeCounter ? 238.0 : 158.0)
                                          .clamp(0.0, bounds.maxWidth);
                                  final reduce =
                                      settings.reduceMotion ||
                                      MediaQuery.disableAnimationsOf(context);
                                  return SizedBox.square(
                                    dimension: diameter,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        TweenAnimationBuilder<double>(
                                          tween: Tween(end: progress),
                                          duration: reduce
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 150,
                                                ),
                                          builder: (context, value, _) =>
                                              CircularProgressIndicator(
                                                value: value,
                                                strokeWidth: 6,
                                                color: colors.primary,
                                                backgroundColor:
                                                    colors.outlineVariant,
                                                semanticsLabel: context.tr(
                                                  'Daily goal progress',
                                                ),
                                              ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(13),
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(
                                              shape: const CircleBorder(),
                                              padding: const EdgeInsets.all(8),
                                            ),
                                            onPressed: () {
                                              _changeCount(
                                                (total) => total + 1,
                                              );
                                              unawaited(_playTap());
                                              if (_haptic)
                                                unawaited(
                                                  HapticFeedback.selectionClick(),
                                                );
                                            },
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                FittedBox(
                                                  child: AnimatedSwitcher(
                                                    duration: reduce
                                                        ? Duration.zero
                                                        : const Duration(
                                                            milliseconds: 120,
                                                          ),
                                                    transitionBuilder:
                                                        (child, motion) =>
                                                            FadeTransition(
                                                              opacity: motion,
                                                              child: child,
                                                            ),
                                                    child: Text(
                                                      '$_total',
                                                      key: ValueKey(_total),
                                                      style: theme
                                                          .textTheme
                                                          .displaySmall
                                                          ?.copyWith(
                                                            color: colors
                                                                .onPrimary,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                                const AppText('Count'),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppText(
                              _total >= _goal
                                  ? 'Daily goal reached'
                                  : 'Goal: {count}',
                              values: {'count': _goal},
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final goal in [33, 99, 100])
                                  ChoiceChip(
                                    label: Text('$goal'),
                                    selected: _goal == goal,
                                    onSelected: (_) {
                                      setState(() => _goal = goal);
                                      _save(
                                        (prefs) => prefs.setInt('target', goal),
                                      );
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.center,
                              children: [
                                TextButton(
                                  onPressed: _editGoal,
                                  child: const AppText('Edit goal'),
                                ),
                                TextButton(
                                  onPressed: _total == 0
                                      ? null
                                      : () =>
                                            _changeCount((total) => total - 1),
                                  child: const AppText('Undo one'),
                                ),
                                TextButton(
                                  onPressed: _total == 0 ? null : _reset,
                                  child: const AppText('Reset'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_storageFailed)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: AppText(
                          'Counts could not be saved on this device.',
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Card(
                      child: ExpansionTile(
                        title: const AppText('Recent days'),
                        subtitle: days.isEmpty
                            ? const AppText('No earlier counts')
                            : null,
                        children: [
                          for (final entry in days.take(14))
                            ListTile(
                              title: Text(
                                DateFormat.yMMMd().format(
                                  DateTime.parse(entry.key),
                                ),
                              ),
                              trailing: Text('${entry.value}'),
                            ),
                          if (days.length > 14)
                            TextButton(
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                useSafeArea: true,
                                builder: (context) => ListView.builder(
                                  itemCount: days.length,
                                  itemBuilder: (context, index) {
                                    final entry = days[index];
                                    return ListTile(
                                      title: Text(
                                        MaterialLocalizations.of(context)
                                            .formatFullDate(
                                              DateTime.parse(entry.key),
                                            ),
                                      ),
                                      trailing: Text('${entry.value}'),
                                    );
                                  },
                                ),
                              ),
                              child: const AppText('View all counts'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

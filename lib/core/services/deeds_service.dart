import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PrayerRecord { completed, missed, excused }

const dailyPrayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

class DeedsService extends ChangeNotifier {
  DeedsService() {
    ready = _restore();
  }

  late final Future<void> ready;
  final _days = <String, Map<String, dynamic>>{};
  SharedPreferences? _prefs;
  Future<void> _writes = Future.value();
  bool _disposed = false;
  bool loaded = false;
  bool storageFailed = false;

  List<DateTime> get recordedDays =>
      _days.keys
          .map(DateTime.tryParse)
          .whereType<DateTime>()
          .where((day) => !day.isAfter(DateUtils.dateOnly(DateTime.now())))
          .toList()
        ..sort((a, b) => b.compareTo(a));

  String keyFor(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      _prefs = prefs;
      final stored = prefs.getString('deeds_data');
      if (stored != null) {
        final decoded = jsonDecode(stored);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>)
              _days[entry.key] = entry.value;
          }
        }
      }
    } catch (_) {
      storageFailed = true;
    }
    loaded = true;
    if (!_disposed) notifyListeners();
  }

  PrayerRecord? prayer(DateTime date, String name) {
    final day = _days[keyFor(date)];
    final status = day?['prayerStates'];
    if (status is Map && status.containsKey(name)) {
      final value = status[name];
      return PrayerRecord.values
          .where((record) => record.name == value)
          .firstOrNull;
    }
    final older = day?['prayers'];
    if (older is Map && older[name == 'Dhuhr' ? 'Zuhr' : name] == true)
      return PrayerRecord.completed;
    return null;
  }

  String note(DateTime date) {
    final data = _days[keyFor(date)];
    return data?['note'] as String? ?? '';
  }

  List<String> legacyNotes(DateTime date) {
    final day = _days[keyFor(date)];
    return [
      for (final key in ['goodDeeds', 'badDeeds'])
        if (day?[key] case final List entries) ...entries.whereType<String>(),
    ];
  }

  bool practice(DateTime date, String name) =>
      _days[keyFor(date)]?[name] == true;

  int counts(DateTime date, String name) {
    final value = _days[keyFor(date)]?[name];
    return value is int && value >= 0 ? value : 0;
  }

  int dhikrCount(DateTime date) => _prefs?.getInt('count_${keyFor(date)}') ?? 0;

  Future<void> setPrayer(
    DateTime date,
    String name,
    PrayerRecord? record,
  ) async {
    await ready;
    if (_disposed || !dailyPrayers.contains(name)) return;
    final data = _days.putIfAbsent(keyFor(date), () => {});
    final old = data['prayerStates'];
    final states = old is Map
        ? Map<String, dynamic>.from(old)
        : <String, dynamic>{};
    states[name] = record?.name;
    data['prayerStates'] = states;
    await _save();
  }

  Future<void> setNote(DateTime date, String text) =>
      _write(date, 'note', text.trim());
  Future<void> setPractice(DateTime date, String name, bool value) =>
      _write(date, name, value);
  Future<void> setCount(DateTime date, String name, int value) =>
      _write(date, name, value.clamp(0, 9999));

  Future<void> _write(DateTime date, String key, Object value) async {
    await ready;
    if (_disposed) return;
    _days.putIfAbsent(keyFor(date), () => {})[key] = value;
    await _save();
  }

  Future<void> _save() {
    final json = jsonEncode(_days);
    notifyListeners();
    _writes = _writes.then((_) async {
      if (storageFailed && _prefs == null) return;
      try {
        if (await _prefs?.setString('deeds_data', json) != true) {
          throw StateError('Journal save failed');
        }
      } catch (_) {
        storageFailed = true;
        if (!_disposed) notifyListeners();
      }
    });
    return _writes;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import 'package:flutter/material.dart';

String formatPrayerApiTime(BuildContext context, String raw, bool use24Hour) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw);
  if (match == null) return raw;
  final hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  if (hour > 23 || minute > 59) return raw;
  final value = TimeOfDay(hour: hour, minute: minute);
  return formatPrayerTime(context, value, use24Hour);
}

String formatPrayerTime(BuildContext context, TimeOfDay time, bool use24Hour) {
  final localizations = MaterialLocalizations.of(context);
  if (use24Hour) {
    return localizations.formatTimeOfDay(time, alwaysUse24HourFormat: true);
  }
  final hour = localizations.formatDecimal(
    time.hour % 12 == 0 ? 12 : time.hour % 12,
  );
  final minute = localizations.formatMinute(time);
  final period = time.period == DayPeriod.am
      ? localizations.anteMeridiemAbbreviation
      : localizations.postMeridiemAbbreviation;
  return '$hour:$minute $period';
}

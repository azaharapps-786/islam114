import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import 'strings_catalog.dart';

String appString(
  String? language,
  String key, [
  Map<String, Object> values = const {},
]) {
  var result = translations[language]?[key] ?? key;
  for (final entry in values.entries) {
    result = result.replaceAll('{${entry.key}}', '${entry.value}');
  }
  return result;
}

extension AppStrings on BuildContext {
  String tr(String key, [Map<String, Object> values = const {}]) =>
      appString(read<SettingsService?>()?.selectedLanguage, key, values);
}

class AppText extends StatelessWidget {
  const AppText(
    this.label, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textDirection,
    this.values = const {},
  });

  final String label;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextDirection? textDirection;
  final Map<String, Object> values;

  @override
  Widget build(BuildContext context) => Text(
    appString(
      context.select((SettingsService? settings) => settings?.selectedLanguage),
      label,
      values,
    ),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
    textDirection: textDirection,
  );
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/surah_model.dart';

const quranLanguages = {
  'english': 'English',
  'assamese': 'অসমীয়া',
  'bengali': 'বাংলা',
  'hindi': 'हिन्दी',
  'arabic': 'العربية',
};

String quranLanguage(Object? value) =>
    value is String && quranLanguages.containsKey(value) ? value : 'english';

typedef QuranReference = ({int surah, int ayah});
typedef QuranText = ({String text, String footnotes, String? sharedWith});
typedef _Edition = Map<QuranReference, QuranText>;

class QuranVerse {
  const QuranVerse({
    required this.number,
    required this.arabic,
    this.translation = '',
    this.transliteration = '',
    this.tafseer = '',
    this.tafseerSharedWith,
    this.footnotes = '',
    this.additionalTranslations = const {},
  });

  final int number;
  final String arabic;
  final String translation;
  final String transliteration;
  final String tafseer;
  final String? tafseerSharedWith;
  final String footnotes;
  final Map<String, String> additionalTranslations;

  Map<String, dynamic> toBookmark() => {
    'arabic': arabic,
    'translation': translation,
    'transliteration': transliteration,
    'tafseer': tafseer,
    'tafseerSharedWith': tafseerSharedWith,
    'footnotes': footnotes,
  };
}

class QuranRepository {
  QuranRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static final instance = QuranRepository();

  final AssetBundle _bundle;
  final _editions = <String, Future<_Edition>>{};
  final _lists = <String, Future<List<Surah>>>{};

  Future<List<Surah>> surahs(String language) async {
    final lang = quranLanguage(language);
    final future = _lists.putIfAbsent(lang, () async {
      final text = await _bundle.loadString(
        'assets/data/surah_list_$lang.json',
      );
      final entries = jsonDecode(text) as List;
      return List.unmodifiable(
        entries.map(
          (row) => Surah.fromJson(row as Map<String, dynamic>, language: lang),
        ),
      );
    });
    try {
      return await future;
    } catch (_) {
      if (identical(_lists[lang], future)) _lists.remove(lang);
      rethrow;
    }
  }

  Future<List<QuranVerse>> chapter(
    int number,
    String language, {
    bool tafseer = false,
    bool transliteration = false,
    Set<String> additionalTranslations = const {},
  }) async {
    if (number < 1 || number > 114) throw RangeError.range(number, 1, 114);
    final lang = quranLanguage(language);
    final extraLanguages = additionalTranslations.where(
      (key) =>
          key != lang && key != 'arabic' && quranLanguages.containsKey(key),
    );
    final keys = {
      'arabic',
      if (lang != 'arabic') lang,
      if (tafseer) '${lang}_tafseer',
      if (transliteration) 'english_transliteration',
      ...extraLanguages,
    };
    final editions = Map.fromEntries(
      await Future.wait(
        keys.map((key) async {
          return MapEntry(key, await _edition(key));
        }),
      ),
    );
    final metadata = (await surahs('english'))[number - 1];
    final primary = editions[lang];
    final notes = editions['${lang}_tafseer'];
    final roman = editions['english_transliteration'];
    final extraEditions = {
      for (final key in extraLanguages) key: editions[key]!,
    };

    return List.unmodifiable([
      for (var ayah = 1; ayah <= metadata.totalVerses; ayah++)
        _verse(
          (surah: number, ayah: ayah),
          editions['arabic']!,
          lang == 'arabic' ? null : primary,
          notes,
          roman,
          extraEditions,
        ),
    ]);
  }

  QuranVerse _verse(
    QuranReference reference,
    _Edition arabicEdition,
    _Edition? translationEdition,
    _Edition? tafseerEdition,
    _Edition? transliterationEdition,
    Map<String, _Edition> extraEditions,
  ) {
    final arabic = arabicEdition[reference]?.text;
    if (arabic == null || arabic.trim().isEmpty) {
      throw FormatException(
        'Missing Arabic ayah ${reference.surah}:${reference.ayah}',
      );
    }
    final translation = translationEdition?[reference];
    final commentary = tafseerEdition?[reference];
    return QuranVerse(
      number: reference.ayah,
      arabic: arabic,
      translation: translation?.text ?? '',
      tafseer: commentary?.text ?? '',
      tafseerSharedWith: commentary?.sharedWith,
      transliteration: transliterationEdition?[reference]?.text ?? '',
      footnotes: translation?.footnotes ?? '',
      additionalTranslations: {
        for (final entry in extraEditions.entries)
          if (entry.value[reference] case final additional?)
            entry.key: additional.text,
      },
    );
  }

  Future<_Edition> _edition(String name) async {
    final cached = _editions.remove(name);
    final future = cached ?? _readEdition(name);
    _editions[name] = future;
    try {
      return await future;
    } catch (_) {
      if (identical(_editions[name], future)) _editions.remove(name);
      rethrow;
    } finally {
      if (_editions.length > 8) _editions.remove(_editions.keys.first);
    }
  }

  Future<_Edition> _readEdition(String name) async {
    final text = await _bundle.loadString(
      'assets/data/quran_$name.json',
      cache: false,
    );
    return compute(indexQuranEdition, (name: name, json: text));
  }
}

/// Normalize the editions' different source schemas using surah and ayah IDs.
/// The text is preserved verbatim from each bundled edition.
_Edition indexQuranEdition(({String name, String json}) source) {
  final data = jsonDecode(source.json);
  final result = <QuranReference, QuranText>{};
  void add(
    int surah,
    int ayah,
    Object? text, [
    Object? footnotes,
    String? sharedWith,
  ]) {
    if (text is! String) return;
    final reference = (surah: surah, ayah: ayah);
    if (result.containsKey(reference)) {
      throw FormatException('Duplicate ayah $surah:$ayah in ${source.name}');
    }
    result[reference] = (
      text: text,
      footnotes: footnotes is String ? footnotes : '',
      sharedWith: sharedWith,
    );
  }

  if (data is Map<String, dynamic>) {
    for (final entry in data.entries) {
      final parts = entry.key.split(':');
      final value = entry.value;
      final target = value is String ? data[value] : value;
      if (target is! Map || target['text'] is! String) {
        throw FormatException(
          'Invalid tafseer reference ${entry.key} in ${source.name}',
        );
      }
      add(
        int.parse(parts[0]),
        int.parse(parts[1]),
        target['text'],
        null,
        value is String ? value : null,
      );
    }
  } else {
    for (final item in data as List) {
      final row = item as Map<String, dynamic>;
      final verses = row['verses'];
      if (verses is List) {
        for (final verse in verses.cast<Map<String, dynamic>>()) {
          add(
            row['id'] as int,
            verse['id'] as int,
            source.name == 'arabic' ? verse['text'] : verse['translation'],
            verse['footnotes'],
          );
        }
      } else if (source.name == 'english_transliteration') {
        add(row['surah_no'] as int, row['verse_no'] as int, row['verse_text']);
      } else {
        add(
          row['sura'] as int,
          row['aya'] as int,
          row['translation'],
          row['footnotes'],
        );
      }
    }
  }
  if (result.length != 6236)
    throw FormatException('Incomplete Quran edition: ${source.name}');
  return result;
}

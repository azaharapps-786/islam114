import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../data/services/quran_repository.dart';
import 'surah_detail_page.dart';

class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final bookmarks =
        settings.getBookmarkedVerses().where((entry) {
          final source = entry['verseData'];
          return entry['surahNumber'] is int &&
              entry['verseNumber'] is int &&
              source is Map &&
              source['tafseer'] != 'Example tafseer text.' &&
              !(source['transliteration'] == 'Bismillahir Rahmanir Rahim' &&
                  source['arabic'] ==
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ' &&
                  source['translation'] ==
                      'In the name of Allah, the Most Gracious, the Most Merciful.');
        }).toList()..sort(
          (a, b) => (b['timestamp'] as int? ?? 0).compareTo(
            a['timestamp'] as int? ?? 0,
          ),
        );
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const AppText('Saved verses')),
      body: bookmarks.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmark_border_rounded,
                      size: 48,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 12),
                    const AppText(
                      'Bookmark an ayah in the Quran reader to see it here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: bookmarks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = bookmarks[index];
                    final data = Map<String, dynamic>.from(
                      entry['verseData'] as Map,
                    );
                    final surah = entry['surahNumber'] as int;
                    final ayah = entry['verseNumber'] as int;
                    final language = quranLanguage(entry['language']);
                    final tafseer = entry['isTafseer'] == true;
                    return ReaderVerseCard(
                      key: ValueKey(entry['key']),
                      surah: surah,
                      verse: QuranVerse(
                        number: ayah,
                        arabic: data['arabic'] as String? ?? '',
                        translation: data['translation'] as String? ?? '',
                        transliteration:
                            data['transliteration'] as String? ?? '',
                        tafseer: data['tafseer'] as String? ?? '',
                        tafseerSharedWith: data['tafseerSharedWith'] as String?,
                        footnotes: data['footnotes'] as String? ?? '',
                      ),
                      tafseer: tafseer,
                      display: SurahDisplaySettings(
                        showArabic: true,
                        showTranslation: language != 'arabic',
                        showTransliteration: false,
                        showTafseer: tafseer,
                        additionalTranslations: const {},
                        additionalTransliterations: const {},
                        additionalTafseers: const {},
                      ),
                      showRoman: false,
                      fontScale: settings.fontScale,
                      bookmarked: true,
                      marked: false,
                      onBookmark: () => settings.toggleBookmark(
                        surahNumber: surah,
                        verseNumber: ayah,
                        verseData: data,
                        language: language,
                        isTafseer: tafseer,
                      ),
                      onOpen: () => Navigator.pushNamed(
                        context,
                        '/surahDetail',
                        arguments: {
                          'surahNumber': surah,
                          'initialVerse': ayah,
                          'language': language,
                          'isTafseer': tafseer,
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}

import '../widgets/feature_notice.dart';
import '../../core/l10n/app_strings.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../core/services/settings_service.dart';
import '../widgets/hadith_card.dart';

typedef _Hadith = ({int number, String arabic, String text, String narrator});
typedef _Chapter = ({
  int number,
  String title,
  String arabic,
  List<_Hadith> hadiths,
});

Future<List<_Chapter>>? _cachedBukhari;

Future<List<_Chapter>> _loadBukhari() async {
  final current = _cachedBukhari ??= () async {
    final text = await rootBundle.loadString(
      'assets/data/sahih_al_bukhari.json',
      cache: false,
    );
    return compute(_indexHadiths, text);
  }();
  try {
    return await current;
  } catch (_) {
    if (identical(_cachedBukhari, current)) _cachedBukhari = null;
    rethrow;
  }
}

List<_Chapter> _indexHadiths(String text) {
  final data = jsonDecode(text) as Map<String, dynamic>;
  final groups = <int, List<_Hadith>>{};
  for (final entry in (data['hadiths'] as List).cast<Map<String, dynamic>>()) {
    final english = entry['english'] as Map<String, dynamic>;
    groups.putIfAbsent(entry['chapterId'] as int, () => []).add((
      number: (entry['idInBook'] ?? entry['id']) as int,
      arabic: entry['arabic'] as String,
      text: english['text'] as String,
      narrator: english['narrator'] as String? ?? '',
    ));
  }
  return [
    for (final entry in (data['chapters'] as List).cast<Map<String, dynamic>>())
      (
        number: entry['id'] as int,
        title: entry['english'] as String,
        arabic: entry['arabic'] as String,
        hadiths: groups[entry['id']] ?? const [],
      ),
  ];
}

class BukhariHadithPage extends StatefulWidget {
  const BukhariHadithPage({super.key});

  @override
  State<BukhariHadithPage> createState() => _BukhariHadithPageState();
}

class _BukhariHadithPageState extends State<BukhariHadithPage> {
  Future<List<_Chapter>> _chapters = _loadBukhari();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: const AppText('Sahih al-Bukhari')),
      body: _HadithLayout(
        hint: 'Search chapter title or number',
        onSearch: (query) => setState(() => _query = query),
        child: FutureBuilder<List<_Chapter>>(
          future: _chapters,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading hadith chapters',
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: OutlinedButton(
                  onPressed: () => setState(() => _chapters = _loadBukhari()),
                  child: const AppText('Retry loading chapters'),
                ),
              );
            }
            final number = int.tryParse(_query);
            final chapters = snapshot.requireData.where((chapter) {
              return number != null
                  ? chapter.number == number
                  : chapter.title.toLowerCase().contains(_query) ||
                        chapter.arabic.contains(_query);
            }).toList();
            if (chapters.isEmpty)
              return const Center(child: AppText('No matching chapters.'));
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: chapters.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final chapter = chapters[index];
                final mark = settings.getLastReadHadith(
                  'bukhari',
                  chapter.number,
                );
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${chapter.number}')),
                    title: Text(chapter.title),
                    subtitle: Text(
                      mark == null
                          ? '${chapter.hadiths.length} narrations'
                          : 'Resume at hadith ${mark['itemNumber']}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RemoteFeatureGate(
                          feature: 'hadith',
                          child: _ChapterPage(
                            chapter: chapter,
                            initialNumber: mark?['itemNumber'] as int?,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ChapterPage extends StatefulWidget {
  const _ChapterPage({required this.chapter, required this.initialNumber});

  final _Chapter chapter;
  final int? initialNumber;

  @override
  State<_ChapterPage> createState() => _ChapterPageState();
}

class _ChapterPageState extends State<_ChapterPage> {
  final _search = TextEditingController();
  String _query = '';
  int? _selectedNumber;
  int _navigationRevision = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _readFrom(int number) {
    FocusScope.of(context).unfocus();
    _search.clear();
    setState(() {
      _query = '';
      _selectedNumber = number;
      _navigationRevision++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final chapter = widget.chapter;
    final number = int.tryParse(_query);
    final hadiths = chapter.hadiths.where((hadith) {
      return number != null
          ? hadith.number == number
          : hadith.text.toLowerCase().contains(_query) ||
                hadith.narrator.toLowerCase().contains(_query) ||
                hadith.arabic.contains(_query);
    }).toList();
    final start = _query.isEmpty
        ? hadiths.indexWhere(
            (hadith) =>
                hadith.number == (_selectedNumber ?? widget.initialNumber),
          )
        : 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(chapter.title),
        actions: [
          IconButton(
            tooltip: settings.showArabic ? 'Hide Arabic' : 'Show Arabic',
            icon: const Icon(Icons.translate),
            onPressed: () => settings.setShowArabic(!settings.showArabic),
          ),
        ],
      ),
      body: _HadithLayout(
        hint: 'Search this chapter',
        controller: _search,
        onSearch: (query) => setState(() => _query = query),
        child: hadiths.isEmpty
            ? const Center(child: AppText('No matching narrations.'))
            : ScrollablePositionedList.builder(
                key: ValueKey((_query, _navigationRevision)),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                initialScrollIndex: start < 0 ? 0 : start,
                itemCount: hadiths.length,
                itemBuilder: (context, index) {
                  final item = hadiths[index];
                  final card = HadithCard(
                    key: ValueKey(item.number),
                    hadithNumber: item.number,
                    textAr: item.arabic,
                    text: item.text,
                    narrator: item.narrator,
                    fontScale: settings.fontScale,
                    showArabic: settings.showArabic,
                    chapterId: chapter.number,
                    chapterName: chapter.title,
                    surahOrChapterNumber: chapter.number,
                  );
                  if (_query.isEmpty) return card;
                  return Column(
                    children: [
                      TextButton(
                        onPressed: () => _readFrom(item.number),
                        child: const AppText('Read from here'),
                      ),
                      card,
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _HadithLayout extends StatelessWidget {
  const _HadithLayout({
    required this.hint,
    this.controller,
    required this.onSearch,
    required this.child,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String> onSearch;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 780),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: controller,
              onChanged: (value) => onSearch(value.trim().toLowerCase()),
              decoration: InputDecoration(
                labelText: hint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

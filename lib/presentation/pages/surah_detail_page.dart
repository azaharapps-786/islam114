import '../../core/l10n/app_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/settings_service.dart';
import '../../data/models/surah_model.dart';
import '../../data/services/quran_repository.dart';
import '../widgets/surah_settings_dialog.dart';

typedef _ReaderContent = ({Surah surah, List<QuranVerse> verses});

class SurahDetailPage extends StatefulWidget {
  const SurahDetailPage({super.key});

  @override
  State<SurahDetailPage> createState() => _SurahDetailPageState();
}

class _SurahDetailPageState extends State<SurahDetailPage> {
  final _repository = QuranRepository.instance;
  final _search = TextEditingController();
  final _positions = ItemPositionsListener.create();
  int? _number;
  String _language = 'english';
  bool _tafseer = false;
  bool _showSearch = false;
  int _target = 0;
  int _listRevision = 0;
  String? _editionKey;
  Future<_ReaderContent>? _content;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_number != null) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    final number = args is Map ? args['surahNumber'] : null;
    final initialVerse = args is Map ? args['initialVerse'] : null;
    _number = number is int ? number : 0;
    _language = quranLanguage(args is Map ? args['language'] : null);
    _tafseer = args is Map && args['isTafseer'] == true;
    _target = initialVerse is int ? initialVerse : 0;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_ReaderContent> _load(bool roman, Set<String> extras) async {
    final data = await (
      _repository.surahs(_language),
      _repository.chapter(
        _number!,
        _language,
        tafseer: _tafseer,
        transliteration: roman,
        additionalTranslations: extras,
      ),
    ).wait;
    return (surah: data.$1[_number! - 1], verses: data.$2);
  }

  void _jumpTo(int number) {
    setState(() {
      _search.clear();
      _showSearch = false;
      _target = number;
      _listRevision++;
    });
  }

  Future<void> _chooseVerse(int count) async {
    String input = '';
    String? error;
    final ayah = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) {
          void submit() {
            final number = int.tryParse(input.trim());
            if (number == null || number < 1 || number > count) {
              update(() => error = 'Enter a number from 1 to $count.');
              return;
            }
            Navigator.pop(dialogContext, number);
          }

          return AlertDialog(
            title: const AppText('Go to ayah'),
            content: TextField(
              autofocus: true,
              keyboardType: TextInputType.number,
              onChanged: (value) => input = value,
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: context.tr('Ayah number'),
                errorText: error,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const AppText('Cancel'),
              ),
              FilledButton(onPressed: submit, child: const AppText('Go')),
            ],
          );
        },
      ),
    );
    if (mounted && ayah != null) _jumpTo(ayah);
  }

  void _showReaderSettings() {
    showDialog<void>(
      context: context,
      builder: (_) =>
          SurahSettingsDialog(language: _language, isTafseerMode: _tafseer),
    );
  }

  String _surahTitle(Surah surah) => switch (_language) {
    'assamese' => surah.assameseName,
    'bengali' => surah.bengaliName,
    'hindi' => surah.hindiName,
    'arabic' => surah.name,
    _ => surah.transliteration,
  };

  Widget _readerError(VoidCallback? retry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.menu_book_outlined,
            color: Theme.of(context).colorScheme.primary,
            size: 36,
          ),
          const SizedBox(height: 12),
          const AppText(
            'This surah could not be loaded.',
            textAlign: TextAlign.center,
          ),
          if (retry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: retry, child: const AppText('Retry')),
          ],
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final display = settings.getSurahDisplaySettings(_language, _tafseer);
    final number = _number!;
    if (number < 1 || number > 114) {
      return Scaffold(
        appBar: AppBar(title: const AppText('Quran reader')),
        body: _readerError(null),
      );
    }
    final roman =
        display.showTransliteration ||
        display.additionalTransliterations['english'] == true;
    final extras = display.additionalTranslations.entries
        .where((value) => value.value)
        .map((value) => value.key)
        .toSet();
    final editionKey = '$roman|${(extras.toList()..sort()).join(',')}';
    if (_editionKey != editionKey || _content == null) {
      if (_editionKey != null) {
        final indices = _positions.itemPositions.value
            .where(
              (position) =>
                  position.itemTrailingEdge > 0 && position.itemLeadingEdge < 1,
            )
            .map((position) => position.index);
        if (!_showSearch && indices.isNotEmpty) {
          _target = indices.reduce((a, b) => a < b ? a : b);
        }
      }
      _editionKey = editionKey;
      _content = _load(roman, extras);
    }

    return FutureBuilder<_ReaderContent>(
      future: _content,
      builder: (context, snapshot) {
        final content = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              content == null
                  ? context.tr('Surah {number}', {'number': number})
                  : _surahTitle(content.surah),
            ),
            actions: [
              if (content != null)
                IconButton(
                  tooltip: context.tr('Go to ayah'),
                  icon: const Icon(Icons.format_list_numbered_rounded),
                  onPressed: () => _chooseVerse(content.verses.length),
                ),
              if (content != null)
                IconButton(
                  tooltip: context.tr(
                    _showSearch ? 'Close search' : 'Search this surah',
                  ),
                  icon: Icon(_showSearch ? Icons.close : Icons.search),
                  onPressed: () {
                    if (_showSearch) {
                      _jumpTo(_target);
                    } else {
                      setState(() => _showSearch = true);
                    }
                  },
                ),
              IconButton(
                tooltip: context.tr('Reading settings'),
                icon: const Icon(Icons.tune_rounded),
                onPressed: _showReaderSettings,
              ),
            ],
          ),
          body: snapshot.hasError
              ? _readerError(() => setState(() => _content = null))
              : content == null
              ? const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading surah',
                  ),
                )
              : SafeArea(
                  top: false,
                  child: _reader(context, content, display, roman, settings),
                ),
        );
      },
    );
  }

  Widget _reader(
    BuildContext context,
    _ReaderContent content,
    SurahDisplaySettings display,
    bool roman,
    SettingsService settings,
  ) {
    final query = _search.text.trim().toLowerCase();
    final queryNumber = int.tryParse(query);
    final items = query.isEmpty
        ? content.verses
        : content.verses.where((verse) {
            if (queryNumber != null) return verse.number == queryNumber;
            return [
              verse.arabic,
              verse.translation,
              verse.tafseer,
              verse.transliteration,
              ...verse.additionalTranslations.values,
            ].any((text) => text.toLowerCase().contains(query));
          }).toList();
    final mark = settings.getLastReadQuran(_number!, isTafseer: _tafseer);
    final title = _surahTitle(content.surah);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Column(
          children: [
            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: TextField(
                  autofocus: true,
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: context.tr('Search ayah text or number'),
                  ),
                ),
              ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: AppText('No ayahs match your search.'))
                  : ScrollablePositionedList.builder(
                      key: ValueKey((_listRevision, query)),
                      itemPositionsListener: _positions,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                      initialScrollIndex: query.isEmpty
                          ? _target.clamp(0, items.length)
                          : 0,
                      itemCount: items.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _SurahHeading(
                            surah: content.surah,
                            label: _tafseer
                                ? 'Tafseer'
                                : quranLanguages[_language]!,
                          );
                        }
                        final verse = items[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ReaderVerseCard(
                            surah: _number!,
                            verse: verse,
                            tafseer: _tafseer,
                            display: display,
                            showRoman: roman,
                            fontScale: settings.fontScale,
                            bookmarked: settings.isBookmarked(
                              _number!,
                              verse.number,
                              _language,
                              _tafseer,
                            ),
                            marked: mark?['itemNumber'] == verse.number,
                            onBookmark: () => settings.toggleBookmark(
                              surahNumber: _number!,
                              verseNumber: verse.number,
                              verseData: verse.toBookmark(),
                              language: _language,
                              isTafseer: _tafseer,
                            ),
                            onMark: () => settings.markQuranLastRead(
                              surahNumber: _number!,
                              verseNumber: verse.number,
                              surahName: title,
                              language: _language,
                              isTafseer: _tafseer,
                            ),
                            onOpen: query.isEmpty
                                ? null
                                : () => _jumpTo(verse.number),
                            onClearMark: mark?['itemNumber'] == verse.number
                                ? () => settings.clearLastReadQuran(
                                    _number!,
                                    isTafseer: _tafseer,
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahHeading extends StatelessWidget {
  const _SurahHeading({required this.surah, required this.label});

  final Surah surah;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Center(
            child: Column(
              children: [
                Text(
                  surah.name,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontSize: 29,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Surah ${surah.id} · ${surah.totalVerses} ayahs · $label',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderVerseCard extends StatelessWidget {
  const ReaderVerseCard({
    super.key,
    required this.surah,
    required this.verse,
    required this.tafseer,
    required this.display,
    required this.showRoman,
    required this.fontScale,
    required this.bookmarked,
    required this.marked,
    required this.onBookmark,
    this.onMark,
    this.onClearMark,
    this.onOpen,
  });

  final int surah;
  final QuranVerse verse;
  final bool tafseer;
  final SurahDisplaySettings display;
  final bool showRoman;
  final double fontScale;
  final bool bookmarked;
  final bool marked;
  final VoidCallback onBookmark;
  final VoidCallback? onMark;
  final VoidCallback? onClearMark;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reference = '$surah:${verse.number}';
    final text = [
      reference,
      verse.arabic,
      if (verse.translation.isNotEmpty) verse.translation,
      if (tafseer && verse.tafseer.isNotEmpty) verse.tafseer,
    ].join('\n\n');
    final showTranslation =
        display.showTranslation && verse.translation.isNotEmpty;
    final showTafseer =
        tafseer && display.showTafseer && verse.tafseer.isNotEmpty;
    final showArabic =
        display.showArabic ||
        (!showTranslation &&
            !showTafseer &&
            !showRoman &&
            verse.additionalTranslations.isEmpty);
    final body = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 16 * fontScale,
      height: 1.5,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 7, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    color: colors.primaryContainer,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 9,
                    ),
                    child: Text(
                      reference,
                      style: TextStyle(color: colors.onPrimaryContainer),
                    ),
                  ),
                ),
                Wrap(
                  children: [
                    IconButton(
                      tooltip: context.tr(
                        bookmarked ? 'Remove bookmark' : 'Bookmark ayah',
                      ),
                      onPressed: onBookmark,
                      icon: Icon(
                        bookmarked ? Icons.bookmark : Icons.bookmark_border,
                      ),
                    ),
                    if (onMark != null)
                      IconButton(
                        tooltip: context.tr(
                          marked ? 'Clear reading marker' : 'Mark as last read',
                        ),
                        onPressed: marked ? onClearMark : onMark,
                        icon: Icon(marked ? Icons.flag : Icons.outlined_flag),
                      ),
                    PopupMenuButton<String>(
                      tooltip: context.tr('Ayah actions'),
                      onSelected: (value) async {
                        if (value == 'copy') {
                          await Clipboard.setData(ClipboardData(text: text));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: AppText('Ayah copied')),
                            );
                          }
                        } else {
                          final box = context.findRenderObject() as RenderBox?;
                          await Share.share(
                            text,
                            sharePositionOrigin: box == null
                                ? null
                                : box.localToGlobal(Offset.zero) & box.size,
                          );
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'copy',
                          child: AppText('Copy ayah'),
                        ),
                        PopupMenuItem(
                          value: 'share',
                          child: AppText('Share ayah'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (showArabic)
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                child: SelectableText(
                  verse.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'Uthmanic',
                    fontSize: 29 * fontScale,
                    height: 1.9,
                  ),
                ),
              ),
            if (showRoman && verse.transliteration.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SelectableText(
                  verse.transliteration,
                  style: body?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            if (showTranslation) SelectableText(verse.translation, style: body),
            for (final extra in verse.additionalTranslations.entries)
              _ReaderNote(label: quranLanguages[extra.key]!, text: extra.value),
            if (showTafseer)
              _ReaderNote(
                label: verse.tafseerSharedWith == null
                    ? 'Tafseer'
                    : 'Tafseer · shared with ${verse.tafseerSharedWith}',
                text: verse.tafseer,
                initiallyExpanded: true,
              ),
            if (showTranslation && verse.footnotes.isNotEmpty)
              _ReaderNote(label: 'Footnotes', text: verse.footnotes),
            if (onOpen != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: onOpen,
                  child: const AppText('Open in surah'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReaderNote extends StatelessWidget {
  const _ReaderNote({
    required this.label,
    required this.text,
    this.initiallyExpanded = false,
  });

  final String label;
  final String text;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(label),
    initiallyExpanded: initiallyExpanded,
    childrenPadding: const EdgeInsets.only(bottom: 8),
    expandedAlignment: AlignmentDirectional.centerStart.resolve(
      Directionality.of(context),
    ),
    children: [SelectableText(text)],
  );
}

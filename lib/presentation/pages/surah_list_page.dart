import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/settings_service.dart';
import '../../data/models/surah_model.dart';
import '../../data/services/quran_repository.dart';

class SurahListPage extends StatefulWidget {
  const SurahListPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<SurahListPage> createState() => _SurahListPageState();
}

class _SurahListPageState extends State<SurahListPage> {
  final _repository = QuranRepository.instance;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String? _language;
  bool _tafseer = false;
  String? _lastAppLanguage;
  late Future<List<Surah>> _surahs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appLanguage = context.watch<SettingsService>().selectedLanguage;
    if (_lastAppLanguage == appLanguage && _language != null) return;
    final isFirstVisit = _lastAppLanguage == null;
    _lastAppLanguage = appLanguage;
    final args = widget.embedded
        ? null
        : ModalRoute.of(context)?.settings.arguments;
    _language = quranLanguage(
      isFirstVisit && args is Map && args['language'] != null
          ? args['language']
          : appLanguage,
    );
    if (isFirstVisit) _tafseer = args is Map && args['isTafseer'] == true;
    _load();
  }

  void _load() => _surahs = _repository.surahs(_language!);

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _matches(Surah surah) {
    final query = _normalize(_search.text);
    if (query.isEmpty) return true;
    final number = int.tryParse(query);
    return number != null
        ? surah.id == number
        : [
            surah.transliteration,
            surah.name,
            surah.translation,
            surah.assameseName,
            surah.bengaliName,
            surah.hindiName,
          ].any((name) => _normalize(name).contains(query));
  }

  String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r"[-’'\s]"), '').trim();

  String _localName(Surah surah) => switch (_language) {
    'assamese' => surah.assameseName,
    'bengali' => surah.bengaliName,
    'hindi' => surah.hindiName,
    'arabic' => surah.name,
    _ => surah.transliteration,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final settings = context.watch<SettingsService>();
    final body = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.embedded)
                      AppText(
                        'The Holy Quran',
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: AppText('Quran'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: AppText('Tafseer'),
                            ),
                          ],
                          selected: {_tafseer},
                          onSelectionChanged: (value) =>
                              setState(() => _tafseer = value.single),
                        ),
                        DropdownButton<String>(
                          value: _language,
                          borderRadius: BorderRadius.circular(14),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _language = value;
                              _load();
                            });
                          },
                          items: [
                            for (final entry in quranLanguages.entries)
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: context.tr('Search surah name or number'),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: context.tr('Clear search'),
                                onPressed: () => setState(_search.clear),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            FutureBuilder<List<Surah>>(
              future: _surahs,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: Center(
                      child: OutlinedButton(
                        onPressed: () => setState(_load),
                        child: const AppText('Retry loading surahs'),
                      ),
                    ),
                  );
                }
                final chapters = snapshot.requireData.where(_matches).toList();
                if (chapters.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(
                        child: AppText('No surahs match your search.'),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  sliver: SliverList.builder(
                    itemCount: chapters.length,
                    itemBuilder: (context, index) {
                      final surah = chapters[index];
                      final mark = settings.getLastReadQuran(
                        surah.id,
                        isTafseer: _tafseer,
                      );
                      final name = _localName(surah);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: colors.primaryContainer,
                              foregroundColor: colors.onPrimaryContainer,
                              child: Text('${surah.id}'),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${surah.totalVerses} ayahs'
                              '${mark != null ? ' · Saved at ayah ${mark['itemNumber']}' : ''}',
                            ),
                            trailing: _language == 'arabic'
                                ? const Icon(Icons.chevron_right)
                                : Text(
                                    surah.name,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontSize: 20,
                                    ),
                                  ),
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/surahDetail',
                              arguments: {
                                'surahNumber': surah.id,
                                'language': _language,
                                'isTafseer': _tafseer,
                                'initialVerse': mark?['itemNumber'],
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );

    return widget.embedded
        ? body
        : Scaffold(
            appBar: AppBar(title: const AppText('The Holy Quran')),
            body: body,
          );
  }
}

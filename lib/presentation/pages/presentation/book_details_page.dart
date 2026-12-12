import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/settings_service.dart';

Future<Map<String, dynamic>> loadStudyBook() async =>
    jsonDecode(
          await rootBundle.loadString(
            'assets/books/quran_and_science/book_content.json',
          ),
        )
        as Map<String, dynamic>;

Map<String, dynamic>? bookChapter(Map<String, dynamic> book, String id) {
  if (id == 'intro') return book['introduction'] as Map<String, dynamic>?;
  if (id == 'conclusion') return book['conclusion'] as Map<String, dynamic>?;
  final back = book['backMatter'] as Map<String, dynamic>;
  final resolved = back[id == 'about' ? 'aboutTheAuthor' : id];
  if (resolved is Map<String, dynamic>) return resolved;
  for (final part in book['parts'] as List) {
    for (final chapter in part['chapters'] as List) {
      if (chapter['id'].toString() == id)
        return chapter as Map<String, dynamic>;
    }
  }
  return null;
}

class BookDetailsPage extends StatefulWidget {
  const BookDetailsPage({super.key, this.chapterId});
  final String? chapterId;

  @override
  State<BookDetailsPage> createState() => _BookDetailsPageState();
}

class _BookDetailsPageState extends State<BookDetailsPage> {
  late Future<Map<String, dynamic>> _book = loadStudyBook();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _book,
    builder: (context, snapshot) {
      final book = snapshot.data;
      final id = widget.chapterId ?? 'intro';
      final chapter = book == null ? null : bookChapter(book, id);
      return Scaffold(
        appBar: AppBar(title: const AppText('Islamic library')),
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : chapter == null
            ? Center(
                child: OutlinedButton(
                  onPressed: () => setState(() => _book = loadStudyBook()),
                  child: const AppText('Retry'),
                ),
              )
            : _ChapterContent(chapter: chapter, id: id),
      );
    },
  );
}

class _ChapterContent extends StatelessWidget {
  const _ChapterContent({required this.chapter, required this.id});
  final Map<String, dynamic> chapter;
  final String id;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final scale = context.watch<SettingsService>().fontScale;
    final body = theme.textTheme.bodyLarge?.copyWith(
      fontSize: 16 * scale,
      height: 1.65,
    );
    final number = int.tryParse(id);
    void open(String id) => Navigator.pushReplacementNamed(
      context,
      '/bookDetails',
      arguments: {'chapterId': id},
    );

    Widget content(String value) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SelectableText(value, style: body),
    );
    Widget section(Map row) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          row['title'].toString(),
          style: theme.textTheme.titleLarge?.copyWith(color: colors.primary),
        ),
        const SizedBox(height: 8),
        content(row['content'].toString()),
      ],
    );
    Widget fields(Object? value) {
      if (value is String && value.trim().isNotEmpty) return content(value);
      if (value is List)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: value.map(fields).toList(),
        );
      if (value is Map)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in value.entries)
              if (entry.value is String)
                content(entry.value as String)
              else
                fields(entry.value),
          ],
        );
      return const SizedBox.shrink();
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 750),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              chapter['title'] as String,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            if (chapter['hook'] case final String hook) content(hook),
            if (chapter['quote'] case final Map quote) fields(quote),
            if (chapter['sections'] case final List sections)
              for (final row in sections.cast<Map>()) section(row),
            if (chapter['readingNotes'] case final List notes)
              Card(
                color: colors.surfaceContainerLow,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppText('Study notes'),
                      const SizedBox(height: 12),
                      for (final row in notes.cast<Map>()) section(row),
                    ],
                  ),
                ),
              ),
            if (chapter['entries'] case final List entries)
              for (final row in entries)
                if (row is Map && row['chapter'] != null)
                  ListTile(
                    title: Text(row['term'].toString()),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(row['chapter'].toString()),
                  )
                else if (row is Map && row['definition'] != null)
                  section({'title': row['term'], 'content': row['definition']})
                else
                  fields(row),
            for (final entry in chapter.entries)
              if (!{
                'id',
                'title',
                'hook',
                'quote',
                'sections',
                'readingNotes',
                'entries',
                'studySources',
              }.contains(entry.key))
                fields(entry.value),
            if (chapter['studySources'] case final List sources)
              for (final source in sources.cast<Map>())
                ListTile(
                  title: Text(source['title'].toString()),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () async {
                    if (!await launchUrl(Uri.parse(source['url'] as String)) &&
                        context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: AppText('Could not open link.'),
                        ),
                      );
                    }
                  },
                ),
            if (number != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        open(number == 1 ? 'intro' : '${number - 1}'),
                    child: const AppText('Previous chapter'),
                  ),
                  FilledButton(
                    onPressed: () =>
                        open(number >= 20 ? 'conclusion' : '${number + 1}'),
                    child: const AppText('Next chapter'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

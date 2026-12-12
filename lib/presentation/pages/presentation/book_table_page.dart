import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import 'book_details_page.dart';

class BookTablePage extends StatefulWidget {
  const BookTablePage({super.key});

  @override
  State<BookTablePage> createState() => _BookTablePageState();
}

class _BookTablePageState extends State<BookTablePage> {
  late Future<Map<String, dynamic>> _book = loadStudyBook();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppText('Contents')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: FutureBuilder(
          future: _book,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            final book = snapshot.data;
            if (book == null)
              return Center(
                child: OutlinedButton(
                  onPressed: () => setState(() => _book = loadStudyBook()),
                  child: const AppText('Retry'),
                ),
              );
            Widget chapter(String title, String id, {bool localized = false}) =>
                ListTile(
                  title: localized ? AppText(title) : Text(title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/bookDetails',
                    arguments: {'chapterId': id},
                  ),
                );
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  book['metadata']['title'] as String,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const AppText('Quran and science · English'),
                const SizedBox(height: 12),
                Card(child: chapter('Introduction', 'intro', localized: true)),
                for (final part in book['parts'] as List)
                  Card(
                    child: ExpansionTile(
                      title: Text(part['title'] as String),
                      children: [
                        for (final item in part['chapters'] as List)
                          chapter(
                            item['title'] as String,
                            item['id'].toString(),
                          ),
                      ],
                    ),
                  ),
                for (final (title, key) in [
                  ('Conclusion', 'conclusion'),
                  ('Glossary', 'glossary'),
                  ('Bibliography', 'bibliography'),
                  ('Topic index', 'index'),
                  ('About the author', 'about'),
                ])
                  Card(child: chapter(title, key, localized: true)),
              ],
            );
          },
        ),
      ),
    ),
  );
}

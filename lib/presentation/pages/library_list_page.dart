import '../widgets/feature_notice.dart';
import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';

import 'presentation/book_table_page.dart';

class LibraryListPage extends StatelessWidget {
  const LibraryListPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppText('Islamic library')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_library_outlined),
                title: const AppText('The Harmony of Two Books'),
                subtitle: const AppText('Quran and science · English'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RemoteFeatureGate(
                      feature: 'library',
                      child: BookTablePage(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

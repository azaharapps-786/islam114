import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/remote_config_service.dart';
import '../widgets/feature_notice.dart';

class MoreOptionsPage extends StatelessWidget {
  const MoreOptionsPage({super.key});

  static const _items = [
    ('Rabbana duas', Icons.menu_book_outlined, '/rabbanaDuas', 'dua'),
    ('Darood', Icons.favorite_border_rounded, '/darood', 'darood'),
    ('Niyat', Icons.mosque_outlined, '/niyat', 'niyat'),
    ('99 Names', Icons.auto_awesome_outlined, '/allahNames', 'allah_names'),
    ('Library', Icons.library_books_outlined, '/library', 'library'),
    ('Amal Namah', Icons.event_note_outlined, '/amalNamah', 'amal_namah'),
  ];

  @override
  Widget build(BuildContext context) {
    final remote = context.watch<RemoteConfigService>();
    final colors = Theme.of(context).colorScheme;
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const AppText('Explore')),
      body: items.isEmpty
          ? const Center(child: AppText('No features available right now.'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final (title, icon, route, key) in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: colors.secondaryContainer,
                              foregroundColor: colors.onSecondaryContainer,
                              child: Icon(icon),
                            ),
                            title: AppText(
                              title,
                              style: remote.isFeatureDisabled(key)
                                  ? TextStyle(
                                      color: colors.error,
                                      decoration: TextDecoration.lineThrough,
                                    )
                                  : null,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => remote.isFeatureDisabled(key)
                                ? showFeatureNotice(context, title, key)
                                : Navigator.pushNamed(context, route),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

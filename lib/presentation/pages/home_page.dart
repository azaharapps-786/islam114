import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/services/remote_config_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/themes/app_theme.dart';
import '../../main.dart' show routeFeatures;
import 'surah_list_page.dart';
import '../widgets/feature_notice.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _destinations = [
    (label: 'Home', icon: Icons.home_outlined, active: Icons.home_rounded),
    (label: 'Quran', icon: Icons.menu_book_outlined, active: Icons.menu_book),
    (label: 'Prayer', icon: Icons.mosque_outlined, active: Icons.mosque),
    (
      label: 'Explore',
      icon: Icons.grid_view_outlined,
      active: Icons.grid_view_rounded,
    ),
  ];

  final _opened = <int>{0};
  int _tab = 0;

  void _select(int tab) => setState(() {
    _opened.add(tab);
    _tab = tab;
  });

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 880;
    final settingsRoute = _available(context, '/settings');
    final savedRoute = _available(context, '/bookmarks');
    final enabled = _available(context, '/surahList');
    final schemes = Theme.of(context).colorScheme;
    final pages = [
      _Dashboard(onQuran: enabled ? () => _select(1) : null),
      enabled
          ? const SurahListPage(embedded: true)
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: AppText(
                  context.watch<RemoteConfigService>().featureNotice('quran') ??
                      'The Quran reader is temporarily unavailable.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
      const _Directory(title: 'Prayer', features: _prayerFeatures),
      const _Directory(title: 'Explore', features: _exploreFeatures),
    ];

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tab != 0) _select(0);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          title: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: schemes.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.mosque_rounded,
                    color: schemes.onPrimaryContainer,
                    size: 23,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text('Islam114'),
            ],
          ),
          actions: [
            if (savedRoute)
              IconButton(
                tooltip: context.tr('Saved verses'),
                icon: const Icon(Icons.bookmark_border_rounded),
                onPressed: () => Navigator.pushNamed(context, '/bookmarks'),
              ),
            if (settingsRoute)
              IconButton(
                tooltip: context.tr('Settings'),
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.pushNamed(context, '/settings'),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Row(
            children: [
              if (desktop) ...[
                NavigationRail(
                  backgroundColor: schemes.surface,
                  labelType: NavigationRailLabelType.all,
                  selectedIndex: _tab,
                  onDestinationSelected: _select,
                  destinations: [
                    for (final item in _destinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.active),
                        label: AppText(item.label),
                      ),
                  ],
                ),
                VerticalDivider(width: 1, color: schemes.outlineVariant),
              ],
              Expanded(
                key: const ValueKey('main-tab-content'),
                child: IndexedStack(
                  index: _tab,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      if (_opened.contains(i))
                        TickerMode(
                          enabled: _tab == i,
                          child: ExcludeFocus(
                            excluding: _tab != i,
                            child: pages[i],
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: desktop
            ? null
            : NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: _select,
                destinations: [
                  for (final item in _destinations)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.active),
                      label: context.tr(item.label),
                    ),
                ],
              ),
      ),
    );
  }
}

bool _available(BuildContext context, String route) {
  final key = routeFeatures[route];
  return key == null ||
      !context.select(
        (RemoteConfigService remote) => remote.isFeatureDisabled(key),
      );
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.onQuran});

  final VoidCallback? onQuran;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsService>();
    final lastRead = settings.getMostRecentQuranMark();
    final number = lastRead?['surahNumber'];
    final name = lastRead?['itemName'];
    final verse = lastRead?['itemNumber'];
    final canResume =
        _available(context, '/surahDetail') &&
        number is int &&
        verse is int &&
        name is String;
    return _PageWidth(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _dateLabel(context, DateTime.now()),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              AppText(
                'Assalamu alaikum',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),
        ),
        if (settings.showReadingCard)
          _ReadingHero(
            title: canResume ? name : 'The Holy Quran',
            detail: canResume
                ? context.tr('Surah {surah} · Ayah {ayah}', {
                    'surah': number,
                    'ayah': verse,
                  })
                : '114 surahs, with translations and tafseer',
            action: canResume ? 'Continue reading' : 'Open Quran',
            onPressed: canResume
                ? () => Navigator.pushNamed(
                    context,
                    '/surahDetail',
                    arguments: {
                      'surahNumber': number,
                      'language': lastRead!['language'],
                      'isTafseer': lastRead['isTafseer'],
                      'initialVerse': verse,
                    },
                  )
                : onQuran,
          ),
        const SizedBox(height: 26),
        _Heading('Daily essentials'),
        const SizedBox(height: 12),
        _FeatureGrid(features: _prayerFeatures.take(4).toList()),
        const SizedBox(height: 26),
        _Heading('Read and learn'),
        const SizedBox(height: 12),
        _FeatureGrid(features: _exploreFeatures.take(4).toList()),
      ],
    );
  }
}

class _ReadingHero extends StatelessWidget {
  const _ReadingHero({
    required this.title,
    required this.detail,
    required this.action,
    required this.onPressed,
  });

  final String title;
  final String detail;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (context.select(
      (SettingsService settings) => settings.accent == AppTheme.monochrome,
    )) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.menu_book_rounded, color: scheme.onSurface),
                const SizedBox(height: 10),
                AppText(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 5),
                AppText(detail),
                if (onPressed != null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(onPressed: onPressed, child: AppText(action)),
                ],
              ],
            ),
          ),
        ),
      );
    }
    const cream = Color(0xFFFFF5D9);
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/islamic_banner.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(0.24, 0.2),
                cacheWidth:
                    (MediaQuery.sizeOf(context).width *
                            MediaQuery.devicePixelRatioOf(context))
                        .round()
                        .clamp(320, 1350),
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFF18463B)),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0D362C),
                      Color(0xF21E4B3E),
                      Color(0x8815382C),
                    ],
                    stops: [0, 0.4, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.menu_book_rounded,
                      color: Color(0xFFF1D092),
                      size: 26,
                    ),
                    const SizedBox(height: 10),
                    AppText(
                      title,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: cream,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.65,
                          ),
                    ),
                    const SizedBox(height: 5),
                    AppText(
                      detail,
                      style: const TextStyle(color: Color(0xFFF4F1E8)),
                    ),
                    if (onPressed != null) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF1D6A1),
                          foregroundColor: const Color(0xFF223B2E),
                        ),
                        onPressed: onPressed,
                        icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                        label: AppText(action),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageWidth extends StatelessWidget {
  const _PageWidth({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    primary: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1020),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: AppText(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class _Directory extends StatelessWidget {
  const _Directory({required this.title, required this.features});

  final String title;
  final List<_Feature> features;

  @override
  Widget build(BuildContext context) => _PageWidth(
    children: [
      _Heading(title),
      const SizedBox(height: 16),
      _FeatureGrid(features: features),
    ],
  );
}

typedef _Feature = ({String name, String route, IconData icon, String detail});

const _prayerFeatures = <_Feature>[
  (
    name: 'Prayer times',
    route: '/namaz',
    icon: Icons.schedule_rounded,
    detail: 'Daily salah schedule',
  ),
  (
    name: 'Qibla',
    route: '/qibla',
    icon: Icons.explore_outlined,
    detail: 'Direction to the Kaaba',
  ),
  (
    name: 'Tasbeeh',
    route: '/tasbeeh',
    icon: Icons.touch_app_outlined,
    detail: 'Dhikr counter',
  ),
  (
    name: 'Hijri calendar',
    route: '/calendar',
    icon: Icons.calendar_month_outlined,
    detail: 'Dates and events',
  ),
  (
    name: 'Amal Namah',
    route: '/amalNamah',
    icon: Icons.checklist_rounded,
    detail: 'Personal deeds and prayers',
  ),
  (
    name: 'Prayer intentions',
    route: '/niyat',
    icon: Icons.volunteer_activism_outlined,
    detail: 'Niyat for salah',
  ),
];

const _exploreFeatures = <_Feature>[
  (
    name: 'Sahih al-Bukhari',
    route: '/hadith',
    icon: Icons.auto_stories_outlined,
    detail: 'Hadith collection',
  ),
  (
    name: 'Quran dictionary',
    route: '/dictionary',
    icon: Icons.translate_rounded,
    detail: 'Look up Quranic words',
  ),
  (
    name: 'Rabbana duas',
    route: '/rabbanaDuas',
    icon: Icons.favorite_border_rounded,
    detail: 'Supplications from the Quran',
  ),
  (
    name: 'Islamic library',
    route: '/library',
    icon: Icons.local_library_outlined,
    detail: 'Reading collection',
  ),
  (
    name: 'Names of Allah',
    route: '/allahNames',
    icon: Icons.star_outline_rounded,
    detail: 'Asma ul Husna',
  ),
  (
    name: 'Darood',
    route: '/darood',
    icon: Icons.wb_twilight_rounded,
    detail: 'Salawat and blessings',
  ),
  (
    name: 'About Islam114',
    route: '/about',
    icon: Icons.info_outline_rounded,
    detail: 'App information',
  ),
];

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.features});

  final List<_Feature> features;

  @override
  Widget build(BuildContext context) {
    final disabled = {
      for (final item in features)
        if (!_available(context, item.route)) item.route,
    };
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final textSize = MediaQuery.textScalerOf(context).scale(14);
        final columns = textSize > 20 || box.maxWidth < 280
            ? 1
            : (box.maxWidth >= 720 ? 4 : 2);
        final width = (box.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final feature in features)
              SizedBox(
                width: width,
                child: Card(
                  key: ValueKey('feature-${feature.route}'),
                  clipBehavior: Clip.antiAlias,
                  color: disabled.contains(feature.route)
                      ? const Color(0xFFFFD6D6)
                      : null,
                  child: InkWell(
                    onTap: disabled.contains(feature.route)
                        ? () => showFeatureNotice(
                            context,
                            feature.name,
                            routeFeatures[feature.route]!,
                          )
                        : () => Navigator.pushNamed(
                            context,
                            feature.route,
                            arguments: {
                              'language': context
                                  .read<SettingsService>()
                                  .selectedLanguage,
                            },
                          ),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: disabled.contains(feature.route)
                                  ? const Color(0xFFB22430)
                                  : colors.primaryContainer,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Icon(
                                disabled.contains(feature.route)
                                    ? Icons.close_rounded
                                    : feature.icon,
                                color: disabled.contains(feature.route)
                                    ? Colors.white
                                    : colors.onPrimaryContainer,
                                size: 21,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AppText(
                            feature.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: disabled.contains(feature.route)
                                  ? Colors.black
                                  : null,
                              decoration: disabled.contains(feature.route)
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: Colors.black,
                              decorationThickness: 2.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AppText(
                            disabled.contains(feature.route)
                                ? 'Temporarily unavailable · Tap for details'
                                : feature.detail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: disabled.contains(feature.route)
                                  ? const Color(0xFF55121B)
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

String _dateLabel(BuildContext context, DateTime date) {
  final day = context.tr(DateFormat('EEEE').format(date));
  final month = context.tr(DateFormat('MMMM').format(date));
  return '$day, ${date.day} $month';
}

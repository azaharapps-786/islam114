import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_strings.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final package = PackageInfo.fromPlatform();
    return Scaffold(
      appBar: AppBar(title: const AppText('About Us')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                'Islam114',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              FutureBuilder<PackageInfo>(
                future: package,
                builder: (context, snapshot) => snapshot.hasData
                    ? AppText(
                        'Version {version}',
                        values: {'version': snapshot.data!.version},
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 12),
              const AppText(
                'Islam114 brings together Quran reading, Hadith, prayer times, Qibla, Tasbeeh and a private journal.',
              ),
              const SizedBox(height: 18),
              const _Heading('Sources and credits'),
              const _Source(
                'Prayer times',
                'AlAdhan calculates the timetable. For congregational prayer, check your local mosque.',
                'https://aladhan.com/prayer-times-api',
              ),
              const _Source(
                'Quran and dictionary',
                'The app includes Arabic Quran text, translations, tafseer and a word index. Dictionary verse translations and individual word glosses are shown separately.',
              ),
              const _Source(
                'Sahih al-Bukhari',
                'Narrations are from the bundled Arabic and English edition of Imam al-Bukhari’s collection. Numbering can vary by edition.',
              ),
              const _Source(
                'Islamic library',
                'The study book includes a bibliography in its own table of contents.',
              ),
              const _Source(
                'Azan, fonts and artwork',
                'The app bundles an azan recording, sound effects, the Uthmanic Hafs font and artwork. Exact distributor and permission records for these materials are still being verified.',
              ),
              const _Source(
                'Firebase Cloud Firestore',
                'Firebase delivers app configuration, banners and update notices.',
                'https://firebase.google.com/docs/firestore',
              ),
              const _Source(
                'Lato typeface',
                'Łukasz Dziedzic and tyPoland · SIL Open Font License 1.1',
                'https://www.latofonts.com/',
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const AppText('Open-source licenses'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Islam114',
                ),
              ),
              const _Heading('Privacy and permissions'),
              const AppText(
                'Qibla calculates the direction on your device. Prayer times send rounded coordinates and timetable choices to AlAdhan. Your journal and Tasbeeh counts are stored on your device. Azan alarms use Android’s alarm and notification permissions.',
              ),
              const _Source(
                'Location and local data controls',
                'You can enter coordinates manually or revoke location access in Android Settings. Removing app data clears journal entries, saved locations, alarm settings and other preferences stored by this installation.',
              ),
              const _Source(
                'Third-party services',
                'Prayer timetable requests include the chosen date, calculation options and rounded coordinates. Device geocoding may use the platform’s service to name a location.',
              ),
              const SizedBox(height: 18),
              const _Heading('Rights and contact'),
              const AppText(
                'Third-party texts, translations, recordings and fonts retain their applicable rights and terms. Contact us with the source and edition if you spot a missing credit, an error, or a permissions concern.',
              ),
              const _Source(
                'Reporting a rights concern',
                'Send the affected screen or asset, the original source, and a way for us to contact you. We will review the report and correct or remove material as appropriate.',
              ),
              const _Source(
                'Contact AzaharApps',
                'azaharapps@gmail.com',
                'mailto:azaharapps@gmail.com',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 6),
    child: AppText(label, style: Theme.of(context).textTheme.titleLarge),
  );
}

class _Source extends StatelessWidget {
  const _Source(this.title, this.description, [this.url]);
  final String title;
  final String description;
  final String? url;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: AppText(title),
    subtitle: AppText(description),
    trailing: url == null ? null : const Icon(Icons.open_in_new),
    onTap: url == null ? null : () => launchUrl(Uri.parse(url!)),
  );
}

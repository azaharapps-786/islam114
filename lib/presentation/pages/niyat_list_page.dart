import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/settings_service.dart';
import 'niyat_details_page.dart';

class NiyatListPage extends StatelessWidget {
  const NiyatListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final selectedLanguage = settings.selectedLanguage;
    final fontScale = settings.fontScale;

    // Comprehensive Translation Map
    final Map<String, Map<String, dynamic>> uiLabels = {
      'english': {
        'header': 'Niyat (Intentions)',
        'special': 'Special Occasions',
        'fard': 'Daily Fard Prayers',
        'sunnah': 'Sunnah & Nawafil',
        'fard_sub': 'Rakats Fard',
        'titles': {
          'Eid-ul-Fitr': 'Eid-ul-Fitr',
          'Eid-ul-Adha': 'Eid-ul-Adha',
          'Janaza Male': 'Janaza (Male)',
          'Janaza Female': 'Janaza (Female)',
          'Fajr Prayer': 'Fajr Prayer',
          'Zuhr Prayer': 'Zuhr Prayer',
          'Asr Prayer': 'Asr Prayer',
          'Maghrib Prayer': 'Maghrib Prayer',
          'Isha Prayer': 'Isha Prayer',
          'Tahajjud': 'Tahajjud',
          'Salat-al-Tasbeeh': 'Salat-al-Tasbeeh',
          'Salat-al-Hajat': 'Salat-al-Hajat',
          'Ishraq Prayer': 'Ishraq Prayer',
        },
        'subs': {
          'tahajjud': 'Late Night Prayer',
          'tasbeeh': 'Prayer of Forgiveness',
          'hajat': 'Prayer for Need',
          'ishraq': 'Post-Sunrise Prayer',
        },
      },
      'hindi': {
        'header': 'नियत (इरादा)',
        'special': 'विशेष अवसर',
        'fard': 'दैनिक फ़र्ज़ नमाज़',
        'sunnah': 'सुन्नत और नवाफिल',
        'fard_sub': 'रकअत फ़र्ज़',
        'titles': {
          'Eid-ul-Fitr': 'ईदुल फ़ित्र',
          'Eid-ul-Adha': 'ईदुल अज़हा',
          'Janaza Male': 'जनाज़ा (पुरुष)',
          'Janaza Female': 'जनाज़ा (स्त्री)',
          'Fajr Prayer': 'फज्र की नमाज़',
          'Zuhr Prayer': 'जुहर की नमाज़',
          'Asr Prayer': 'असर की नमाज़',
          'Maghrib Prayer': 'मग़रिब की नमाज़',
          'Isha Prayer': 'ईशा की नमाज़',
          'Tahajjud': 'तहज्जुद',
          'Salat-al-Tasbeeh': 'सलात-अल-तस्बीह',
          'Salat-al-Hajat': 'सलात-अल-हाजत',
          'Ishraq Prayer': 'इशराक की नमाज़',
        },
        'subs': {
          'tahajjud': 'देर रात की नमाज़',
          'tasbeeh': 'क्षमा की नमाज़',
          'hajat': 'ज़रूरत के लिए नमाज़',
          'ishraq': 'सूर्योदय के बाद की नमाज़',
        },
      },
      'bengali': {
        'header': 'নিয়ত (উদ্দেশ্য)',
        'special': 'বিশেষ দিনসমূহ',
        'fard': 'দৈনিক ফরজ নামাজ',
        'sunnah': 'সুন্নত ও নফল',
        'fard_sub': 'রাকাত ফরজ',
        'titles': {
          'Eid-ul-Fitr': 'ঈদুল ফিতর',
          'Eid-ul-Adha': 'ঈদুল আযহা',
          'Janaza Male': 'জানাজা (পুরুষ)',
          'Janaza Female': 'জানাজা (নারী)',
          'Fajr Prayer': 'ফজর নামাজ',
          'Zuhr Prayer': 'যোহর নামাজ',
          'Asr Prayer': 'আসর নামাজ',
          'Maghrib Prayer': 'মাগরিব নামাজ',
          'Isha Prayer': 'এশা নামাজ',
          'Tahajjud': 'তাহাজ্জুদ',
          'Salat-al-Tasbeeh': 'সালাতুত তাসবীহ',
          'Salat-al-Hajat': 'সালাতুল হাজত',
          'Ishraq Prayer': 'ইশরাক নামাজ',
        },
        'subs': {
          'tahajjud': 'শেষ রাতের নামাজ',
          'tasbeeh': 'ক্ষমা প্রার্থনার নামাজ',
          'hajat': 'প্রয়োজনের নামাজ',
          'ishraq': 'সূর্যোদয়ের পরের নামাজ',
        },
      },
      'assamese': {
        'header': 'নিয়ত (অভিপ্ৰায়)',
        'special': 'বিশেষ অনুষ্ঠানসমূহ',
        'fard': 'দৈনিক ফৰজ নামাজ',
        'sunnah': 'ছুন্নত আৰু নফল',
        'fard_sub': 'ৰাকাত ফৰজ',
        'titles': {
          'Eid-ul-Fitr': 'ঈদুল ফিতৰ',
          'Eid-ul-Adha': 'ঈদুল আজহা',
          'Janaza Male': 'জানাজা (পুৰুষ)',
          'Janaza Female': 'জানাজা (মহিলা)',
          'Fajr Prayer': 'ফজৰ নামাজ',
          'Zuhr Prayer': 'জোহৰ নামাজ',
          'Asr Prayer': 'আছৰ নামাজ',
          'Maghrib Prayer': 'মাগৰিব নামাজ',
          'Isha Prayer': 'এশা নামাজ',
          'Tahajjud': 'তাহাজ্জুদ',
          'Salat-al-Tasbeeh': 'ছালাতুত তাছবীহ',
          'Salat-al-Hajat': 'ছালাতুল হাজত',
          'Ishraq Prayer': 'ইশ্বৰাক নামাজ',
        },
        'subs': {
          'tahajjud': 'শেষ নিশাৰ নামাজ',
          'tasbeeh': 'ক্ষমাৰ নামাজ',
          'hajat': 'প্ৰয়োজনৰ নামাজ',
          'ishraq': 'সূৰ্যোদয়ৰ পাছৰ নামাজ',
        },
      },
    };

    final labels =
        uiLabels[selectedLanguage.toLowerCase()] ?? uiLabels['english']!;
    final titles = labels['titles'] as Map<String, String>;
    final subs = labels['subs'] as Map<String, String>;

    final theme = Theme.of(context);
    final groups = [
      (
        labels['special'] as String,
        Icons.star_outline,
        [
          ('Eid-ul-Fitr', 'Eid-ul-Fitr', ''),
          ('Eid-ul-Adha', 'Eid-ul-Adha', ''),
          ('Janaza Niyat (Male Deceased)', 'Janaza Male', ''),
          ('Janaza Niyat (Female Deceased)', 'Janaza Female', ''),
        ],
      ),
      (
        labels['fard'] as String,
        Icons.mosque_outlined,
        [
          for (final (id, count) in [
            ('Fajr Prayer', 2),
            ('Zuhr Prayer', 4),
            ('Asr Prayer', 4),
            ('Maghrib Prayer', 3),
            ('Isha Prayer', 4),
          ])
            (id, id, '$count ${labels['fard_sub']}'),
        ],
      ),
      (
        labels['sunnah'] as String,
        Icons.auto_awesome_outlined,
        [
          for (final (id, note) in [
            ('Tahajjud', 'tahajjud'),
            ('Salat-al-Tasbeeh', 'tasbeeh'),
            ('Salat-al-Hajat', 'hajat'),
            ('Ishraq Prayer', 'ishraq'),
          ])
            (id, id, subs[note] ?? ''),
        ],
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(labels['header'] as String)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final (heading, icon, entries) in groups) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                  child: Text(heading, style: theme.textTheme.titleMedium),
                ),
                Card(
                  child: Column(
                    children: [
                      for (final (id, title, note) in entries)
                        ListTile(
                          leading: Icon(icon, color: theme.colorScheme.primary),
                          title: Text(
                            titles[title] ?? title,
                            style: TextStyle(fontSize: 16 * fontScale),
                          ),
                          subtitle: note.isEmpty ? null : Text(note),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => NiyatDetailsPage(
                                title: id,
                                language: selectedLanguage,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

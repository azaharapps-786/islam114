import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/settings_service.dart';
import '../../data/services/quran_repository.dart';

class DaroodPage extends StatelessWidget {
  const DaroodPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final selection = settings.daroodLanguage;
    final preferred = selection ?? settings.selectedLanguage;
    final lang = preferred == 'arabic' ? 'english' : quranLanguage(preferred);
    final sections = settings.daroodSections;
    final scale = settings.fontScale;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final transliterations = _darood['transliterations'] as Map<String, String>;
    final translations = _darood['translations'] as Map<String, String>;
    final choices = [
      ('Arabic text', 1),
      ('Transliteration', 2),
      ('Translation', 4),
    ];
    return Scaffold(
      appBar: AppBar(title: const AppText('Durood-e-Ibrahimi')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey(selection),
                        initialValue: selection ?? '',
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.tr('Darood language'),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: AppText('Use app language'),
                          ),
                          for (final entry in quranLanguages.entries)
                            if (entry.key != 'arabic')
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                        ],
                        onChanged: (value) => settings.setDaroodLanguage(
                          value == '' ? null : value,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final (label, bit) in choices)
                            FilterChip(
                              label: AppText(label),
                              selected: sections & bit != 0,
                              onSelected: sections == bit
                                  ? null
                                  : (_) => settings.setDaroodSections(
                                      sections ^ bit,
                                    ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              for (final (label, bit, content) in [
                ('Arabic text', 1, _darood['arabic']! as String),
                ('Transliteration', 2, transliterations[lang]!),
                ('Translation', 4, translations[lang]!),
              ])
                if (sections & bit != 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Card(
                      color: bit == 1 ? colors.primaryContainer : null,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppText(
                              label,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: bit == 1
                                    ? colors.onPrimaryContainer
                                    : colors.primary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SelectableText(
                              content,
                              textDirection: bit == 1
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              textAlign: bit == 1
                                  ? TextAlign.right
                                  : TextAlign.start,
                              style: TextStyle(
                                fontSize: (bit == 1 ? 27 : 16) * scale,
                                height: bit == 1 ? 1.9 : 1.6,
                                fontFamily: bit == 1 ? 'Uthmanic' : null,
                                color: bit == 1
                                    ? colors.onPrimaryContainer
                                    : colors.onSurface,
                              ),
                            ),
                          ],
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
}

const Map<String, Object> _darood = {
  'arabic':
      'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
  'transliterations': {
    'english':
        'Allahumma salli \'ala Muhammadin wa \'ala ali Muhammadin kama sallayta \'ala Ibrahima wa \'ala ali Ibrahima innaka Hamidun Majid. Allahumma barik \'ala Muhammadin wa \'ala ali Muhammadin kama barakta \'ala Ibrahima wa \'ala ali Ibrahima innaka Hamidun Majid.',
    'hindi':
        'अल्लाहुम्मा सल्लि अला मुहम्मदिन व अला आलि मुहम्मदिन कमा सल्लैता अला इब्राहीमा व अला आलि इब्राहीमा इन्नका हमीदुन मजीद। अल्लाहुम्मा बारिक अला मुहम्मदिन व अला आलि मुहम्मदिन कमा बारक्ता अला इब्राहीमा व अला आलि इब्राहीमा इन्नका हमीदुन मजीद।',
    'bengali':
        'আল্লাহুম্মা সাল্লি আলা মুহাম্মাদিওঁ ওয়া আলা আলি মুহাম্মাদিন কামা সাল্লাইতা আলা ইব্রাহীমা ওয়া আলা আলি ইব্রাহীমা ইন্নাকা হামীদুম মাজীদ। আল্লাহুম্মা বারিক আলা মুহাম্মাদিওঁ ওয়া আলা আলি মুহাম্মাদিন কামা বারাকতা আলা ইব্রাহীমা ওয়া আলা আলি ইব্রাহীমা ইন্নাকা হামীদুম মাজীদ।',
    'assamese':
        'আল্লাহুম্মা ছাল্লি আলা মুহাম্মাদিওঁ ওয়া আলা আলি মুহাম্মাদিন কামা ছাল্লাইতা আলা ইব্ৰাহীমা ওয়া আলা আলি ইব্ৰাহীমা ইন্নাকা হামীদুম মাজীদ। আল্লাহুম্মা বাৰিক আলা মুহাম্মাদিওঁ ওয়া আলা আলি মুহাম্মাদিন কামা বাৰাকতা আলা ইব্ৰাহীমা ওয়া আলা আলি ইব্ৰাহীমা ইন্নাকা হামীদুম মাজীদ।',
  },
  'translations': {
    'english':
        'O Allah, let Your Peace come upon Muhammad and the family of Muhammad, as you have sent peace upon Ibrahim and his family. Truly, You are Praiseworthy and Glorious. O Allah, bless Muhammad and the family of Muhammad, as you have blessed Ibrahim and his family. Truly, You are Praiseworthy and Glorious.',
    'hindi':
        'ऐ अल्लाह! रहमत नाज़िल फर मुहम्मद (सल्लल्लाहु अलैहि वसल्लम) पर और उनकी आल (औलाद) पर, जिस तरह तूने रहमत नाज़िल फरमाई इब्राहीम (अलैहिस्सलाम) पर और उनकी आल पर, निश्चय ही तू प्रशंसा के योग्य और महिमावान है। ऐ अल्लाह! मुहम्मद (सल्लल्लाहु अलैहि वसल्लम) और उनके परिवार को बरकत दे, जैसे तूने इब्राहीम (अलैहिस्सलाम) और उनके परिवार को बरकत दी। निश्चय ही तू प्रशंसा के योग्य और महिमावान है।',
    'bengali':
        'হে আল্লাহ! মুহাম্মদ (সা.) ও তাঁর বংশধরদের ওপর রহমত বর্ষণ করুন, যেভাবে আপনি ইব্রাহিম (আ.) ও তাঁর বংশধরদের ওপর রহমত বর্ষণ করেছিলেন। নিশ্চয়ই আপনি প্রশংসিত ও সম্মানিত। হে আল্লাহ! মুহাম্মদ (সা.) ও তাঁর পরিবারবর্গের ওপর বরকত বর্ষণ করুন, যেমন আপনি ইব্রাহিম (আ.) ও তাঁর পরিবারবর্গের ওপর বরকত বর্ষণ করেছিলেন। নিশ্চয়ই আপনি সর্বপ্রশংসিত, মহিমান্বিত।',
    'assamese':
        'হে আল্লাহ! মুহাম্মদ (ছাঃ) আৰু তেওঁৰ বংশধৰসকলৰ ওপৰত ৰহমত বৰ্ষণ কৰক, যেনেকৈ আপুনি ইব্ৰাহিম (আঃ) আৰু তেওঁৰ বংশধৰসকলৰ ওপৰত ৰহমত বৰ্ষণ কৰিছিল। নিশ্চয় আপুনি সকলো প্ৰশংসাৰ যোগ্য, মহিমান্বিত। হে আল্লাহ! মুহাম্মদ (ছাঃ) আৰু তেওঁৰ পৰিয়ালবৰ্গৰ ওপৰত বৰকত দান কৰক, যিদৰে আপুনি ইব্ৰাহীম (আঃ) আৰু তেওঁৰ পৰিয়ালবৰ্গৰ ওপৰত বৰকত দান কৰিছিল। নিশ্চয় আপুনি সকলো প্ৰশংসাৰ যোগ্য, মহিমান্বিত।',
  },
};

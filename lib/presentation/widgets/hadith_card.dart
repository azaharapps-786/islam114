import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/settings_service.dart';

class HadithCard extends StatefulWidget {
  const HadithCard({
    super.key,
    required this.hadithNumber,
    required this.textAr,
    required this.text,
    this.narrator,
    required this.fontScale,
    this.showArabic = true,
    required this.chapterId,
    required this.chapterName,
    required this.surahOrChapterNumber,
  });

  final int hadithNumber;
  final String textAr;
  final String text;
  final String? narrator;
  final double fontScale;
  final bool showArabic;
  final int chapterId;
  final String chapterName;
  final int surahOrChapterNumber;

  @override
  State<HadithCard> createState() => _HadithCardState();
}

class _HadithCardState extends State<HadithCard> {
  bool _highlighted = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final marked = settings.isHadithLastRead(
      'bukhari',
      widget.chapterId,
      widget.hadithNumber,
    );
    final title = 'Hadith ${widget.hadithNumber}';
    final content = [
      'Sahih al-Bukhari ${widget.hadithNumber} (Chapter ${widget.surahOrChapterNumber})',
      if (widget.showArabic) widget.textAr,
      if (widget.narrator case final narrator? when narrator.isNotEmpty)
        narrator,
      widget.text,
    ].join('\n\n');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: _highlighted ? colors.secondaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                Wrap(
                  children: [
                    IconButton(
                      tooltip: marked
                          ? 'Clear reading marker'
                          : 'Mark hadith as last read',
                      icon: Icon(marked ? Icons.flag : Icons.outlined_flag),
                      onPressed: () {
                        if (marked) {
                          settings.clearLastReadHadith(
                            'bukhari',
                            widget.chapterId,
                          );
                        } else {
                          settings.markHadithLastRead(
                            bookKey: 'bukhari',
                            chapterId: widget.chapterId,
                            hadithNumber: widget.hadithNumber,
                            chapterName: widget.chapterName,
                          );
                        }
                      },
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Hadith actions',
                      onSelected: (action) async {
                        if (action == 'highlight') {
                          setState(() => _highlighted = !_highlighted);
                        } else if (action == 'copy') {
                          await Clipboard.setData(ClipboardData(text: content));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: AppText('Hadith copied')),
                            );
                          }
                        } else {
                          final box = context.findRenderObject() as RenderBox?;
                          await Share.share(
                            content,
                            sharePositionOrigin: box == null
                                ? null
                                : box.localToGlobal(Offset.zero) & box.size,
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'highlight',
                          child: Text(
                            _highlighted ? 'Remove highlight' : 'Highlight',
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'copy',
                          child: AppText('Copy'),
                        ),
                        const PopupMenuItem(
                          value: 'share',
                          child: AppText('Share'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (widget.showArabic)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SelectableText(
                  widget.textAr,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 22 * widget.fontScale,
                    height: 1.65,
                  ),
                ),
              ),
            if (widget.narrator case final narrator? when narrator.isNotEmpty)
              Text(
                narrator,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                ),
              ),
            const SizedBox(height: 4),
            SelectableText(
              widget.text,
              style: TextStyle(fontSize: 16 * widget.fontScale, height: 1.55),
            ),
          ],
        ),
      ),
    );
  }
}

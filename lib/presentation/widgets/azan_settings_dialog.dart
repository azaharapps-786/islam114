import '../../core/l10n/app_strings.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/providers/prayer_times_provider.dart';

class AzanSettingsDialog extends StatefulWidget {
  const AzanSettingsDialog({super.key});

  @override
  State<AzanSettingsDialog> createState() => _AzanSettingsDialogState();
}

class _AzanSettingsDialogState extends State<AzanSettingsDialog> {
  final _preview = AudioPlayer();

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  Future<void> _togglePreview(bool playing) async {
    try {
      if (playing) {
        await _preview.stop();
      } else {
        await _preview.play(AssetSource('audio/azan.mp3'));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Azan audio is unavailable on this device.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PrayerTimesProvider>();
    return AlertDialog(
      scrollable: true,
      title: const AppText('Azan audio'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const AppText('Enable in-app azan'),
            subtitle: const AppText(
              'Plays while Islam114 is open, using your device location.',
            ),
            value: provider.azanEnabled,
            onChanged: provider.setAzanEnabled,
          ),
          if (provider.azanEnabled)
            for (final prayer in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'])
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: AppText(prayer),
                value: provider.prayerAzanEnabled[prayer] ?? false,
                onChanged: (value) =>
                    provider.setPrayerAzanEnabled(prayer, value),
              ),
          StreamBuilder<PlayerState>(
            stream: _preview.onPlayerStateChanged,
            builder: (context, state) {
              final playing = state.data == PlayerState.playing;
              return OutlinedButton.icon(
                onPressed: () => _togglePreview(playing),
                icon: Icon(playing ? Icons.stop : Icons.play_arrow),
                label: AppText(playing ? 'Stop preview' : 'Preview azan'),
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Done'),
        ),
      ],
    );
  }
}

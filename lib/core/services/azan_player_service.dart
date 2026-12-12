import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AzanPlayerService {
  static final AzanPlayerService _instance = AzanPlayerService._();
  factory AzanPlayerService() => _instance;
  AzanPlayerService._();

  static const _asset = 'audio/azan.mp3';
  final _player = AudioPlayer();

  Future<void> playAzan({String prayerName = ''}) async {
    try {
      await _player.stop();
      await _player.play(AssetSource(_asset));
    } catch (error) {
      debugPrint('Azan playback unavailable: ${error.runtimeType}');
      rethrow;
    }
  }
}

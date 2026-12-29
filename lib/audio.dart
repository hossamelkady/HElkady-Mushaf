import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'data.dart';

/// Per-ayah recitation streamed from the EveryAyah collection.
///
/// Nothing is bundled: an ayah is fetched when the reader asks for it, so the
/// app stays small and the APK carries no audio rights beyond the source note
/// shown on the «المصادر والحقوق» screen.
class Recitation {
  static const reciter = 'الشيخ محمود خليل الحصري — مرتّل';
  static const quality = 'MP3 64kbps';
  static const sourceName = 'EveryAyah.com';
  static const sourceUrl = 'https://everyayah.com/';
  static const licenseNote =
      'ملفات التلاوة تُبثّ عند الطلب من مجموعة EveryAyah المجانية، ولا تُضمَّن في التطبيق. حقوق التلاوة والتسجيل لأصحابها.';
  static const _base = 'https://everyayah.com/data/Husary_64kbps/';

  static final AudioPlayer _player = AudioPlayer();

  /// 'surah:ayah' of the ayah being played, or null when idle.
  static final ValueNotifier<String?> current = ValueNotifier(null);
  static final ValueNotifier<bool> buffering = ValueNotifier(false);
  static bool _wired = false;

  static String urlFor(int surah, int ayah) =>
      '$_base${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';

  static void _wire() {
    if (_wired) return;
    _wired = true;
    _player.processingStateStream.listen((state) {
      if (state != ProcessingState.completed) return;
      final parts = (current.value ?? '').split(':');
      if (parts.length == 2) {
        final s = int.parse(parts[0]);
        final a = int.parse(parts[1]);
        final next = QuranData.ofSurah(s).where((x) => x.a > a).toList();
        if (next.isNotEmpty) {
          play(s, next.first.a);
          return;
        }
      }
      stop();
    });
  }

  static Future<void> play(int surah, int ayah) async {
    _wire();
    buffering.value = true;
    current.value = '$surah:$ayah';
    try {
      await _player.setUrl(urlFor(surah, ayah));
      await _player.play();
    } catch (e) {
      current.value = null;
      buffering.value = false;
      throw RecitationError('تعذّر تشغيل التلاوة. تأكد من الاتصال بالإنترنت.');
    }
    buffering.value = false;
  }

  static Future<void> stop() async {
    current.value = null;
    buffering.value = false;
    await _player.stop();
  }

  static Future<void> toggle(int surah, int ayah) async {
    if (current.value == '$surah:$ayah') {
      await stop();
    } else {
      await play(surah, ayah);
    }
  }
}

class RecitationError implements Exception {
  final String message;
  RecitationError(this.message);
  @override
  String toString() => message;
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'data.dart';
import 'downloads.dart';

/// One reciter available on EveryAyah, addressed by its folder on the server.
class Reciter {
  final String id, name, folder, quality;
  const Reciter(this.id, this.name, this.folder, this.quality);
}

/// Per-ayah recitation streamed from the EveryAyah collection.
///
/// Nothing is bundled: an ayah is fetched when the reader asks for it, so the
/// app stays small and the APK carries no audio rights beyond the source note
/// shown on the «المصادر والحقوق» screen.
class Recitation {
  static const sourceName = 'EveryAyah.com';
  static const sourceUrl = 'https://everyayah.com/';
  static const licenseNote =
      'ملفات التلاوة تُبثّ عند الطلب من مجموعة EveryAyah المجانية، ولا تُضمَّن في التطبيق. حقوق كل تلاوة وتسجيلها لأصحابها.';

  static const reciters = <Reciter>[
    Reciter('husary', 'الشيخ محمود خليل الحصري', 'Husary_64kbps', 'مرتّل • 64kbps'),
    Reciter('minshawy', 'الشيخ محمد صديق المنشاوي', 'Minshawy_Murattal_128kbps', 'مرتّل • 128kbps'),
    Reciter('basit', 'الشيخ عبد الباسط عبد الصمد', 'Abdul_Basit_Murattal_64kbps', 'مرتّل • 64kbps'),
    Reciter('alafasy', 'الشيخ مشاري العفاسي', 'Alafasy_64kbps', '64kbps'),
    Reciter('sudais', 'الشيخ عبد الرحمن السديس', 'Abdurrahmaan_As-Sudais_64kbps', '64kbps'),
  ];

  /// 'surah' keeps playing ayah after ayah; 'ayah' stops at the end of one ayah.
  static const modes = {'surah': 'السورة كاملة', 'ayah': 'آية بآية'};

  static final AudioPlayer _player = AudioPlayer();

  static Reciter reciterById(String id) =>
      reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);

  static String urlFor(String reciterId, int surah, int ayah) {
    final r = reciterById(reciterId);
    return 'https://everyayah.com/data/${r.folder}/${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';
  }

  /// 'surah:ayah' of the ayah being played, or null when idle.
  static final ValueNotifier<String?> current = ValueNotifier(null);
  static final ValueNotifier<bool> playing = ValueNotifier(false);
  static final ValueNotifier<bool> buffering = ValueNotifier(false);
  static final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  static final ValueNotifier<Duration?> duration = ValueNotifier(null);

  /// Read by the auto-advance listener; kept in sync with the saved setting.
  static String mode = 'surah';
  /// Memorisation repeat: play the same ayah this many times before moving on.
  static final ValueNotifier<int> repeat = ValueNotifier(1);
  static int _played = 0;
  static String reciterId = 'husary';
  static bool _wired = false;

  /// Playback speed, 0.5x to 2x, kept across ayahs and restarts.
  static double speed = 1.0;
  static const speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  /// Sleep timer: minutes left, or null when no timer is running.
  static final ValueNotifier<int?> sleepLeft = ValueNotifier(null);
  static DateTime? _sleepUntil;
  static Timer? _sleepTick;

  /// Pauses playback after [minutes]. Any existing timer is replaced.
  static void startSleepTimer(int minutes) {
    cancelSleepTimer();
    _sleepUntil = DateTime.now().add(Duration(minutes: minutes));
    sleepLeft.value = minutes;
    _sleepTick = Timer.periodic(const Duration(seconds: 1), (_) {
      final until = _sleepUntil;
      if (until == null) return;
      final left = until.difference(DateTime.now());
      if (left.isNegative || left.inSeconds <= 0) {
        cancelSleepTimer();
        _player.pause();
        return;
      }
      final mins = left.inSeconds <= 60 ? 1 : (left.inSeconds / 60).ceil();
      if (sleepLeft.value != mins) sleepLeft.value = mins;
    });
  }

  static void cancelSleepTimer() {
    _sleepTick?.cancel();
    _sleepTick = null;
    _sleepUntil = null;
    sleepLeft.value = null;
  }

  static Future<void> setSpeed(double v) async {
    speed = v;
    try {
      await _player.setSpeed(v);
    } catch (_) {
      // No source loaded yet; the speed is applied when playback starts.
    }
  }

  static void _wire() {
    if (_wired) return;
    _wired = true;
    _player.playerStateStream.listen((state) {
      playing.value = state.playing && state.processingState != ProcessingState.completed;
      if (state.processingState == ProcessingState.completed) _onCompleted();
    });
    _player.positionStream.listen((p) => position.value = p);
    _player.durationStream.listen((d) => duration.value = d);
  }

  static void _onCompleted() {
    if (repeat.value > 1 && _played + 1 < repeat.value) {
      _played++;
      final parts = (current.value ?? '').split(':');
      if (parts.length == 2) {
        play(int.parse(parts[0]), int.parse(parts[1]));
        return;
      }
    }
    _played = 0;
    if (mode == 'ayah') {
      stop();
      return;
    }
    final parts = (current.value ?? '').split(':');
    if (parts.length != 2) {
      stop();
      return;
    }
    final s = int.parse(parts[0]);
    final a = int.parse(parts[1]);
    final next = QuranData.ofSurah(s).where((x) => x.a > a).toList();
    if (next.isEmpty) {
      stop();
      return;
    }
    play(s, next.first.a);
  }

  static Future<void> play(int surah, int ayah) async {
    _wire();
    if (current.value != '$surah:$ayah') _played = 0;
    buffering.value = true;
    current.value = '$surah:$ayah';
    position.value = Duration.zero;
    duration.value = null;
    try {
      final local = await Downloads.localPath(reciterId, surah, ayah);
      if (local != null) {
        await _player.setFilePath(local);
      } else {
        await _player.setUrl(urlFor(reciterId, surah, ayah));
      }
      await _player.setSpeed(speed);
      await _player.play();
    } catch (_) {
      current.value = null;
      buffering.value = false;
      throw RecitationError('تعذّر تشغيل التلاوة. تأكد من الاتصال بالإنترنت.');
    }
    buffering.value = false;
  }

  /// Plays a whole surah from [fromAyah] to its end.
  static Future<void> playSurah(int surah, {int fromAyah = 1}) async {
    mode = 'surah';
    await play(surah, fromAyah);
  }

  static Future<void> toggle(int surah, int ayah) async {
    if (current.value == '$surah:$ayah') {
      if (playing.value) {
        await pause();
      } else {
        await resume();
      }
    } else {
      await play(surah, ayah);
    }
  }

  static Future<void> pause() => _player.pause();

  static Future<void> resume() => _player.play();

  static Future<void> stop() async {
    current.value = null;
    playing.value = false;
    buffering.value = false;
    position.value = Duration.zero;
    duration.value = null;
    await _player.stop();
  }

  static Future<void> next() async {
    final parts = (current.value ?? '').split(':');
    if (parts.length != 2) return;
    final s = int.parse(parts[0]);
    final a = int.parse(parts[1]);
    final rest = QuranData.ofSurah(s).where((x) => x.a > a).toList();
    if (rest.isNotEmpty) await play(s, rest.first.a);
  }

  static Future<void> previous() async {
    final parts = (current.value ?? '').split(':');
    if (parts.length != 2) return;
    final s = int.parse(parts[0]);
    final a = int.parse(parts[1]);
    final before = QuranData.ofSurah(s).where((x) => x.a < a).toList();
    if (before.isNotEmpty) await play(s, before.last.a);
  }

  /// [fraction] of the current ayah, from the progress bar.
  static Future<void> seekFraction(double fraction) async {
    final d = duration.value;
    if (d == null) return;
    final ms = (d.inMilliseconds * fraction.clamp(0.0, 1.0)).round();
    await _player.seek(Duration(milliseconds: ms));
  }

  static Future<void> setReciter(String id) async {
    reciterId = id;
    final parts = (current.value ?? '').split(':');
    if (parts.length == 2 && current.value != null) {
      await play(int.parse(parts[0]), int.parse(parts[1]));
    }
  }
}

class RecitationError implements Exception {
  final String message;
  RecitationError(this.message);
  @override
  String toString() => message;
}

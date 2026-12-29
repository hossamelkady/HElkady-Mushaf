import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'audio.dart';
import 'data.dart';

/// Offline recitation: downloads every ayah of one surah for the chosen reciter
/// so it plays without a connection. Files live in the app's documents folder.
class Downloads {
  /// 'reciter:surah' -> number of ayat already on disk.
  static final ValueNotifier<Map<String, int>> progress = ValueNotifier({});
  static final ValueNotifier<Set<String>> active = ValueNotifier({});

  static String keyOf(String reciter, int surah) => '$reciter:$surah';

  static Future<Directory> _root() async =>
      Directory('${(await getApplicationDocumentsDirectory()).path}/audio');

  static Future<Directory> dirFor(String reciter, int surah) async {
    final root = await _root();
    final dir = Directory('${root.path}/$reciter/$surah');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String?> localPath(String reciter, int surah, int ayah) async {
    final dir = await dirFor(reciter, surah);
    final f = File('${dir.path}/$ayah.mp3');
    return await f.exists() && await f.length() > 1000 ? f.path : null;
  }

  static Future<int> downloadedCount(String reciter, int surah) async {
    final dir = await dirFor(reciter, surah);
    var n = 0;
    await for (final e in dir.list()) {
      if (e is File && e.path.endsWith('.mp3') && await e.length() > 1000) n++;
    }
    return n;
  }

  /// Downloads the missing ayat of one surah, reporting progress through
  /// [progress]. Safe to call again: existing files are skipped.
  static Future<void> downloadSurah(String reciter, int surah) async {
    final key = keyOf(reciter, surah);
    if (active.value.contains(key)) return;
    active.value = {...active.value, key};
    final ayahs = QuranData.ofSurah(surah);
    final dir = await dirFor(reciter, surah);
    var done = await downloadedCount(reciter, surah);
    progress.value = {...progress.value, key: done};
    final client = HttpClient();
    try {
      for (final a in ayahs) {
        final f = File('${dir.path}/${a.a}.mp3');
        if (await f.exists() && await f.length() > 1000) continue;
        try {
          final req = await client.getUrl(Uri.parse(Recitation.urlFor(reciter, surah, a.a)));
          final res = await req.close();
          if (res.statusCode != 200) continue;
          final bytes = <int>[];
          await for (final chunk in res) {
            bytes.addAll(chunk);
          }
          if (bytes.length < 1000) continue;
          await f.writeAsBytes(bytes, flush: true);
          done++;
          progress.value = {...progress.value, key: done};
        } catch (_) {
          // one bad ayah should not stop the whole surah
        }
      }
    } finally {
      client.close();
      active.value = active.value.where((e) => e != key).toSet();
    }
  }

  static Future<void> deleteSurah(String reciter, int surah) async {
    final dir = await dirFor(reciter, surah);
    if (await dir.exists()) await dir.delete(recursive: true);
    progress.value = {...progress.value, keyOf(reciter, surah): 0};
  }
}

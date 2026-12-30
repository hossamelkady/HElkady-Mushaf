import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'theme.dart';

class Settings {
  final ValueNotifier<double> fontSize = ValueNotifier(24);
  final ValueNotifier<double> lineHeight = ValueNotifier(2.1);
  final ValueNotifier<String> fontFamily = ValueNotifier('KfgqpcHafs');
  final ValueNotifier<String> tafsir = ValueNotifier('muyassar');
  final ValueNotifier<String> translation = ValueNotifier('english_saheeh');
  final ValueNotifier<String> reciter = ValueNotifier('husary');
  final ValueNotifier<String> audioMode = ValueNotifier('surah');
  final ValueNotifier<String> palette = ValueNotifier('light');
  final ValueNotifier<int> accent = ValueNotifier(0xFF1B5E20);
  final ValueNotifier<bool> autoNight = ValueNotifier(false);
  final ValueNotifier<int> nightStart = ValueNotifier(19);
  final ValueNotifier<int> nightEnd = ValueNotifier(6);
  final ValueNotifier<bool> khatmaEnabled = ValueNotifier(false);
  final ValueNotifier<int> khatmaPages = ValueNotifier(20);
  final ValueNotifier<String> khatmaStart = ValueNotifier('');
  final ValueNotifier<String> khatmaEnd = ValueNotifier('');
  final ValueNotifier<int> khatmaRestDay = ValueNotifier(-1);
  final ValueNotifier<double> audioSpeed = ValueNotifier(1.0);
  final ValueNotifier<String> lastSearch = ValueNotifier('');
  final ValueNotifier<Map<String, String>> notes = ValueNotifier(<String, String>{});
  final ValueNotifier<bool> hifzMode = ValueNotifier(false);
  final ValueNotifier<bool> wirdReminder = ValueNotifier(false);
  final ValueNotifier<int> wirdHour = ValueNotifier(20);
  final ValueNotifier<int> wirdMinute = ValueNotifier(0);
  late final SharedPreferences _prefs;

  static const tafsirNames = {
    'muyassar': 'التفسير الميسّر (مجمع الملك فهد)',
    'jalalayn': 'تفسير الجلالين',
    'saadi': 'تفسير السعدي',
    'ibnkathir': 'تفسير ابن كثير',
  };

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    fontSize.value = _prefs.getDouble('fontSize') ?? 24;
    lineHeight.value = _prefs.getDouble('lineHeight') ?? 2.1;
    fontFamily.value = _prefs.getString('fontFamily') ?? 'KfgqpcHafs';
    tafsir.value = _prefs.getString('tafsir') ?? 'muyassar';
    translation.value = _prefs.getString('translation') ?? 'english_saheeh';
    reciter.value = _prefs.getString('reciter') ?? 'husary';
    audioMode.value = _prefs.getString('audioMode') ?? 'surah';
    palette.value = _prefs.getString('palette') ?? 'light';
    accent.value = _prefs.getInt('accent') ?? 0xFF1B5E20;
    autoNight.value = _prefs.getBool('autoNight') ?? false;
    nightStart.value = _prefs.getInt('nightStart') ?? 19;
    nightEnd.value = _prefs.getInt('nightEnd') ?? 6;
    khatmaEnabled.value = _prefs.getBool('khatmaEnabled') ?? false;
    khatmaPages.value = _prefs.getInt('khatmaPages') ?? 20;
    khatmaStart.value = _prefs.getString('khatmaStart') ?? '';
    khatmaEnd.value = _prefs.getString('khatmaEnd') ?? '';
    khatmaRestDay.value = _prefs.getInt('khatmaRestDay') ?? -1;
    audioSpeed.value = _prefs.getDouble('audioSpeed') ?? 1.0;
    lastSearch.value = _prefs.getString('lastSearch') ?? '';
    hifzMode.value = _prefs.getBool('hifzMode') ?? false;
    wirdReminder.value = _prefs.getBool('wirdReminder') ?? false;
    wirdHour.value = _prefs.getInt('wirdHour') ?? 20;
    wirdMinute.value = _prefs.getInt('wirdMinute') ?? 0;
    final rawNotes = _prefs.getString('notes');
    if (rawNotes != null && rawNotes.isNotEmpty) {
      try {
        notes.value = Map<String, String>.from(jsonDecode(rawNotes) as Map);
      } catch (_) {
        notes.value = <String, String>{};
      }
    }
    Recitation.reciterId = reciter.value;
    Recitation.mode = audioMode.value;
    Recitation.speed = audioSpeed.value;
  }

  Future<void> setFontSize(double v) async {
    fontSize.value = v;
    await _prefs.setDouble('fontSize', v);
  }

  Future<void> setLineHeight(double v) async {
    lineHeight.value = v;
    await _prefs.setDouble('lineHeight', v);
  }

  Future<void> setFontFamily(String v) async {
    fontFamily.value = v;
    await _prefs.setString('fontFamily', v);
  }

  Future<void> setTafsir(String v) async {
    tafsir.value = v;
    await _prefs.setString('tafsir', v);
  }

  Future<void> setTranslation(String v) async {
    translation.value = v;
    await _prefs.setString('translation', v);
  }

  Future<void> setReciter(String v) async {
    reciter.value = v;
    Recitation.reciterId = v;
    await _prefs.setString('reciter', v);
  }

  Future<void> setAudioMode(String v) async {
    audioMode.value = v;
    Recitation.mode = v;
    await _prefs.setString('audioMode', v);
  }

  Future<void> setPalette(String v) async {
    palette.value = v;
    await _prefs.setString('palette', v);
  }

  Future<void> setAccent(int v) async {
    accent.value = v;
    await _prefs.setInt('accent', v);
  }

  Future<void> setAutoNight(bool v) async {
    autoNight.value = v;
    await _prefs.setBool('autoNight', v);
  }

  Future<void> setNightWindow(int start, int end) async {
    nightStart.value = start;
    nightEnd.value = end;
    await _prefs.setInt('nightStart', start);
    await _prefs.setInt('nightEnd', end);
  }

  Future<void> setKhatma({bool? enabled, int? pages}) async {
    if (enabled != null) {
      khatmaEnabled.value = enabled;
      await _prefs.setBool('khatmaEnabled', enabled);
      if (enabled && khatmaStart.value.isEmpty) {
        final now = DateTime.now();
        khatmaStart.value =
            '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        await _prefs.setString('khatmaStart', khatmaStart.value);
      }
    }
    if (pages != null) {
      khatmaPages.value = pages;
      await _prefs.setInt('khatmaPages', pages);
    }
  }

  Future<void> setKhatmaEnd(String v) async {
    khatmaEnd.value = v;
    await _prefs.setString('khatmaEnd', v);
  }

  Future<void> setKhatmaRestDay(int v) async {
    khatmaRestDay.value = v;
    await _prefs.setInt('khatmaRestDay', v);
  }

  Future<void> setAudioSpeed(double v) async {
    audioSpeed.value = v;
    Recitation.speed = v;
    await Recitation.setSpeed(v);
    await _prefs.setDouble('audioSpeed', v);
  }

  Future<void> setLastSearch(String v) async {
    if (lastSearch.value == v) return;
    lastSearch.value = v;
    await _prefs.setString('lastSearch', v);
  }

  Future<void> restartKhatma() async {
    final now = DateTime.now();
    khatmaStart.value =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await _prefs.setString('khatmaStart', khatmaStart.value);
    await setKhatmaEnd('');
  }

  /// The palette actually in use: the chosen one, or the night palette when
  /// automatic night mode is on and the clock is inside the night window.
  Palette activePalette({DateTime? now}) {
    final chosen = Palettes.byId(palette.value);
    if (!autoNight.value) return chosen;
    final hour = (now ?? DateTime.now()).hour;
    final start = nightStart.value;
    final end = nightEnd.value;
    final inNight = start <= end ? (hour >= start && hour < end) : (hour >= start || hour < end);
    return inNight ? Palettes.byId('night') : chosen;
  }

  List<String> get bookmarks => _prefs.getStringList('bookmarks') ?? [];
  bool isBookmarked(int s, int a) => bookmarks.contains('$s:$a');

  Future<void> toggleBookmark(int s, int a) async {
    final list = bookmarks;
    final key = '$s:$a';
    if (list.contains(key)) {
      list.remove(key);
    } else {
      list.add(key);
    }
    await _prefs.setStringList('bookmarks', list);
  }

  // ---- Notes on ayahs -----------------------------------------------------

  String? note(int s, int a) => notes.value['$s:$a'];

  Future<void> setNote(int s, int a, String text) async {
    final map = Map<String, String>.from(notes.value);
    final key = '$s:$a';
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      map.remove(key);
    } else {
      map[key] = trimmed;
    }
    notes.value = map;
    await _prefs.setString('notes', jsonEncode(map));
  }

  Future<void> setWirdReminder(bool v) async {
    wirdReminder.value = v;
    await _prefs.setBool('wirdReminder', v);
  }

  Future<void> setWirdTime(int hour, int minute) async {
    wirdHour.value = hour;
    wirdMinute.value = minute;
    await _prefs.setInt('wirdHour', hour);
    await _prefs.setInt('wirdMinute', minute);
  }

  Future<void> setHifzMode(bool v) async {
    hifzMode.value = v;
    await _prefs.setBool('hifzMode', v);
  }

  // ---- Backup -------------------------------------------------------------

  /// Everything the reader has built up, as one JSON document: bookmarks,
  /// notes, reading position, the khatma plan and the display settings.
  String exportBackup() {
    final doc = <String, dynamic>{
      'app': 'آيات',
      'format': 1,
      'exported': DateTime.now().toIso8601String(),
      'bookmarks': bookmarks,
      'notes': notes.value,
      'lastRead': lastRead,
      'khatma': {
        'enabled': khatmaEnabled.value,
        'pages': khatmaPages.value,
        'start': khatmaStart.value,
        'end': khatmaEnd.value,
        'restDay': khatmaRestDay.value,
      },
      'settings': {
        'fontSize': fontSize.value,
        'lineHeight': lineHeight.value,
        'fontFamily': fontFamily.value,
        'tafsir': tafsir.value,
        'translation': translation.value,
        'reciter': reciter.value,
        'audioMode': audioMode.value,
        'audioSpeed': audioSpeed.value,
        'palette': palette.value,
        'accent': accent.value,
        'autoNight': autoNight.value,
        'nightStart': nightStart.value,
        'nightEnd': nightEnd.value,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(doc);
  }

  /// Merges a backup back in. Anything already on the device that the backup
  /// does not mention is kept, so restoring never wipes newer work.
  Future<String> importBackup(String raw) async {
    final Map<String, dynamic> doc;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return 'الملف مش نسخة احتياطية صحيحة.';
      doc = decoded;
    } catch (_) {
      return 'مش قادر أقرا النص ده كنسخة احتياطية.';
    }
    var addedMarks = 0;
    var addedNotes = 0;
    final incomingMarks = (doc['bookmarks'] as List?)?.cast<String>() ?? const <String>[];
    final marks = bookmarks;
    for (final m in incomingMarks) {
      if (!marks.contains(m)) {
        marks.add(m);
        addedMarks++;
      }
    }
    await _prefs.setStringList('bookmarks', marks);
    final incomingNotes = (doc['notes'] as Map?)?.cast<String, String>() ?? const <String, String>{};
    final merged = Map<String, String>.from(notes.value);
    incomingNotes.forEach((k, v) {
      if (!merged.containsKey(k)) {
        merged[k] = v;
        addedNotes++;
      }
    });
    notes.value = merged;
    await _prefs.setString('notes', jsonEncode(merged));
    final khatma = (doc['khatma'] as Map?)?.cast<String, dynamic>();
    if (khatma != null) {
      await setKhatma(
        enabled: (khatma['enabled'] as bool?) ?? khatmaEnabled.value,
        pages: (khatma['pages'] as num?)?.toInt(),
      );
      if ((khatma['start'] as String?)?.isNotEmpty == true) {
        khatmaStart.value = khatma['start'] as String;
        await _prefs.setString('khatmaStart', khatmaStart.value);
      }
      await setKhatmaEnd((khatma['end'] as String?) ?? '');
      await setKhatmaRestDay((khatma['restDay'] as num?)?.toInt() ?? -1);
    }
    final last = doc['lastRead'] as String?;
    if (last != null && last.isNotEmpty && lastRead == null) {
      await _prefs.setString('lastRead', last);
    }
    final st = (doc['settings'] as Map?)?.cast<String, dynamic>();
    if (st != null) {
      if (st['fontSize'] is num) await setFontSize((st['fontSize'] as num).toDouble());
      if (st['lineHeight'] is num) await setLineHeight((st['lineHeight'] as num).toDouble());
      if (st['fontFamily'] is String) await setFontFamily(st['fontFamily'] as String);
      if (st['tafsir'] is String) await setTafsir(st['tafsir'] as String);
      if (st['translation'] is String) await setTranslation(st['translation'] as String);
      if (st['palette'] is String) await setPalette(st['palette'] as String);
      if (st['accent'] is num) await setAccent((st['accent'] as num).toInt());
      if (st['autoNight'] is bool) await setAutoNight(st['autoNight'] as bool);
      if (st['nightStart'] is num && st['nightEnd'] is num) {
        await setNightWindow((st['nightStart'] as num).toInt(), (st['nightEnd'] as num).toInt());
      }
      if (st['audioSpeed'] is num) await setAudioSpeed((st['audioSpeed'] as num).toDouble());
    }
    return 'تم الاستيراد: $addedMarks علامة و$addedNotes ملاحظة جديدة.';
  }

  String? get lastRead => _prefs.getString('lastRead');
  Future<void> setLastRead(int s, int a) => _prefs.setString('lastRead', '$s:$a');
}

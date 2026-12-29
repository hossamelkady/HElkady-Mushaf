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
    Recitation.reciterId = reciter.value;
    Recitation.mode = audioMode.value;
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

  Future<void> restartKhatma() async {
    final now = DateTime.now();
    khatmaStart.value =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await _prefs.setString('khatmaStart', khatmaStart.value);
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

  String? get lastRead => _prefs.getString('lastRead');
  Future<void> setLastRead(int s, int a) => _prefs.setString('lastRead', '$s:$a');
}

import 'dart:convert';
import 'dart:io' show GZipCodec;

import 'package:flutter/services.dart' show rootBundle;

/// QuranEnc translations of the meanings of the Quran.
///
/// Each bundled edition is pinned to one version, recorded in
/// `assets/data/translations/index.json` by `tool/fetch_content.py`, so the app
/// never mixes versions of the same translation.
class TranslationInfo {
  final String key, title, description, language, direction, version, url;
  final int lastUpdate, ayat;
  const TranslationInfo(this.key, this.title, this.description, this.language, this.direction,
      this.version, this.url, this.lastUpdate, this.ayat);

  String get label => '$title — v$version';
}

/// One footnote of a translated ayah, with the number the source gave it.
class Footnote {
  final int n;
  final String text;
  const Footnote(this.n, this.text);
}

class Translations {
  static const sourceName = 'QuranEnc.com';
  static const sourceUrl = 'https://quranenc.com/en/home/api';
  static const sourceHome = 'https://quranenc.com/ar/home';
  static const licenseNote =
      'ترجمات معاني القرآن الكريم من موقع QuranEnc، تُستخدم كما هي دون تعديل مع ذكر المصدر.';
  static const _dir = 'assets/data/translations';

  static List<TranslationInfo> list = [];
  static bool loaded = false;
  static final Map<String, Map<String, Map<String, String>>> _cache = {};
  static final Map<String, Map<String, Map<String, List<Footnote>>>> _notes = {};

  static Future<void> loadIndex() async {
    if (loaded) return;
    final raw = await rootBundle.loadString('$_dir/index.json');
    final doc = jsonDecode(raw) as Map<String, dynamic>;
    list = (doc['translations'] as List)
        .map((e) => TranslationInfo(
              e['key'] as String,
              e['title'] as String,
              (e['description'] ?? '') as String,
              e['language_iso_code'] as String,
              e['direction'] as String,
              e['version'] as String,
              e['url'] as String,
              (e['last_update'] ?? 0) as int,
              (e['ayat'] ?? 0) as int,
            ))
        .toList();
    loaded = true;
  }

  static TranslationInfo? info(String key) {
    for (final t in list) {
      if (t.key == key) return t;
    }
    return null;
  }

  /// Ayah text of one surah in the given translation, keyed by ayah number.
  static Future<Map<String, String>> ofSurah(String key, int surah) async {
    if (!_cache.containsKey(key)) {
      final bytes = await rootBundle.load('$_dir/$key.json.gz');
      final str = utf8.decode(GZipCodec().decode(bytes.buffer.asUint8List()));
      final map = jsonDecode(str) as Map<String, dynamic>;
      _cache[key] = map.map((k, v) =>
          MapEntry(k, (v as Map<String, dynamic>).map((k2, v2) => MapEntry(k2, v2.toString()))));
    }
    return _cache[key]![surah.toString()] ?? const {};
  }

  /// The footnotes of one ayah in one translation. The numbers are stripped
  /// from the reading text, so this is how the reader still reaches them.
  static Future<List<Footnote>> footnotesOf(String key, int surah, int ayah) async {
    try {
      if (!_notes.containsKey(key)) {
        final bytes = await rootBundle.load('$_dir/$key.notes.json.gz');
        final str = utf8.decode(GZipCodec().decode(bytes.buffer.asUint8List()));
        final map = jsonDecode(str) as Map<String, dynamic>;
        _notes[key] = map.map((s, v) => MapEntry(
              s,
              (v as Map<String, dynamic>).map((a, list) => MapEntry(
                    a,
                    (list as List)
                        .map((e) => Footnote((e as List)[0] as int, e[1] as String))
                        .toList(),
                  )),
            ));
      }
      return _notes[key]![surah.toString()]?[ayah.toString()] ?? const [];
    } catch (_) {
      return const [];
    }
  }
}

class HadithCategory {
  final String id, title;
  final int count;
  final String? parent;
  const HadithCategory(this.id, this.title, this.count, this.parent);
}

class Hadith {
  final String id, title, text, grade, attribution, explanation, reference;
  final List<String> hints, cats;
  const Hadith(this.id, this.title, this.text, this.grade, this.attribution, this.explanation,
      this.reference, this.hints, this.cats);
}

/// HadeethEnc Arabic hadith library, bundled for offline use.
class Hadiths {
  static const sourceName = 'HadeethEnc.com';
  static const sourceUrl = 'https://hadeethenc.com/en/api-docs';
  static const sourceHome = 'https://hadeethenc.com/ar/home';
  static const licenseNote =
      'المحتوى الحديثي من موسوعة HadeethEnc، متاح للاستخدام مع ذكر المصدر، ويُعرض كما ورد دون تعديل.';

  static List<Hadith> all = [];
  static List<HadithCategory> categories = [];
  static String generated = '';
  static int count = 0;
  static int categoryCount = 0;
  static bool loaded = false;
  static bool loading = false;
  static bool metaLoaded = false;

  /// Small file with the library's size and snapshot date, so the sources
  /// screen can show them without decoding the whole library.
  static Future<void> loadMeta() async {
    if (metaLoaded) return;
    final raw = await rootBundle.loadString('assets/data/hadiths_meta.json');
    final doc = jsonDecode(raw) as Map<String, dynamic>;
    generated = (doc['generated'] ?? '') as String;
    count = (doc['count'] ?? 0) as int;
    categoryCount = (doc['categories'] ?? 0) as int;
    metaLoaded = true;
  }

  static Future<void> load() async {
    if (loaded || loading) return;
    loading = true;
    final bytes = await rootBundle.load('assets/data/hadiths.json.gz');
    final doc = jsonDecode(utf8.decode(GZipCodec().decode(bytes.buffer.asUint8List())))
        as Map<String, dynamic>;
    generated = (doc['generated'] ?? '') as String;
    count = (doc['count'] ?? 0) as int;
    categories = (doc['categories'] as List)
        .map((e) => HadithCategory(
              e['id'] as String,
              e['title'] as String,
              (e['count'] ?? 0) as int,
              e['parent'] as String?,
            ))
        .toList();
    all = (doc['hadiths'] as List)
        .map((e) => Hadith(
              e['id'] as String,
              (e['title'] ?? '') as String,
              (e['text'] ?? '') as String,
              (e['grade'] ?? '') as String,
              (e['attribution'] ?? '') as String,
              (e['explanation'] ?? '') as String,
              (e['reference'] ?? '') as String,
              ((e['hints'] ?? const []) as List).cast<String>(),
              ((e['cats'] ?? const []) as List).cast<String>(),
            ))
        .toList();
    categoryCount = categories.length;
    metaLoaded = true;
    loaded = true;
    loading = false;
  }

  static List<HadithCategory> roots() => categories.where((c) => c.parent == null).toList();

  static List<HadithCategory> children(String id) =>
      categories.where((c) => c.parent == id).toList();

  static HadithCategory? category(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  static List<Hadith> inCategory(String id) => all.where((h) => h.cats.contains(id)).toList();

  static List<Hadith> search(String query) {
    final q = normArHadith(query);
    if (q.length < 2) return const [];
    return all
        .where((h) => normArHadith(h.text).contains(q) || normArHadith(h.title).contains(q))
        .take(300)
        .toList();
  }
}

String normArHadith(String s) => s
    .replaceAll(RegExp(r'[ً-ٰٟۖ-ۭـ]'), '')
    .replaceAll(RegExp(r'[أإآٱا]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[«»".,:;؟،]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

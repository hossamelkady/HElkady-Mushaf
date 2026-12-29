import 'dart:convert';
import 'dart:io' show GZipCodec;

import 'package:flutter/services.dart' show rootBundle;

/// One ayah's words on a printed mushaf line.
class PageSeg {
  final int s, a;
  final String text;
  const PageSeg(this.s, this.a, this.text);
}

/// One of the 15 lines of a printed page: a surah header, a basmala, or text.
class PageLine {
  final String type; // 'h' header, 'b' basmala, 'l' line of text
  final String header;
  final List<PageSeg> segs;
  const PageLine(this.type, this.header, this.segs);
}

class PageLayout {
  final int n;
  final List<PageLine> lines;
  const PageLayout(this.n, this.lines);
}

/// The 604 printed Madani pages, line by line, so the app can show the mushaf
/// as it is printed instead of a reflowed text.
///
/// The page and line breaks are the printed ones; the wording is the Uthmani
/// text of the same mushaf. Credit is shown on the sources screen.
class MushafPages {
  static const sourceName = 'Quran.com';
  static const sourceUrl = 'https://quran.com';
  static const credit =
      'تخطيط الصفحات والسطور (مصحف المدينة، ٦٠٤ صفحة، ١٥ سطر) من بيانات Quran.com، عبر مجموعة zonetecde/mushaf-layout.';
  static const totalPages = 604;

  static List<PageLayout> pages = [];
  static bool loaded = false;

  static Future<void> load() async {
    if (loaded) return;
    final bytes = await rootBundle.load('assets/data/pages.json.gz');
    final doc = jsonDecode(utf8.decode(GZipCodec().decode(bytes.buffer.asUint8List())))
        as Map<String, dynamic>;
    pages = (doc['pages'] as List).map((p) {
      final m = p as Map<String, dynamic>;
      final lines = (m['lines'] as List).map((l) {
        final lm = l as Map<String, dynamic>;
        final type = lm['t'] as String;
        if (type != 'l') {
          return PageLine(type, (lm['x'] ?? '') as String, const []);
        }
        final segs = (lm['s'] as List).map((s) {
          final arr = s as List;
          return PageSeg(arr[0] as int, arr[1] as int, arr[2] as String);
        }).toList();
        return PageLine('l', '', segs);
      }).toList();
      return PageLayout(m['n'] as int, lines);
    }).toList();
    loaded = true;
  }

  /// The printed page an ayah falls on.
  static int pageOf(int surah, int ayah) {
    for (final p in pages) {
      for (final l in p.lines) {
        for (final s in l.segs) {
          if (s.s == surah && s.a == ayah) return p.n;
        }
      }
    }
    return 1;
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

/// «آية اليوم» — the same ayah for everyone on a given day.
///
/// The 366 picks live in `assets/data/ayah_daily.json` so the home-screen
/// widget, which is native and has no Flutter running, shows the same ayah.
class AyahOfDay {
  static List<Map<String, dynamic>> picks = [];

  static Future<void> load() async {
    if (picks.isNotEmpty) return;
    final raw = await rootBundle.loadString('assets/data/ayah_daily.json');
    picks = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }
}

Ayah ayahOfDay({DateTime? now}) {
  final day = now ?? DateTime.now();
  final start = DateTime(day.year, 1, 1);
  final index = (day.difference(start).inDays).clamp(0, 365);
  if (AyahOfDay.picks.length == 366) {
    final pick = AyahOfDay.picks[index];
    final s = pick['s'] as int;
    final a = pick['a'] as int;
    for (final x in QuranData.ofSurah(s)) {
      if (x.a == a) return x;
    }
  }
  return QuranData.ayahs[index % QuranData.ayahs.length];
}

class AyahOfDayCard extends StatelessWidget {
  final Settings settings;
  const AyahOfDayCard({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    if (QuranData.ayahs.isEmpty) return const SizedBox.shrink();
    final ayah = ayahOfDay();
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) =>
                ReadingPage(settings: settings, surahId: ayah.s, initialAyah: ayah.a))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.wb_sunny_outlined, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text('آية اليوم', style: theme.textTheme.titleSmall),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                ayah.t.length > 220 ? '${ayah.t.substring(0, 220)}…' : ayah.t,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontFamily: settings.fontFamily.value, fontSize: 20, height: 2.0),
              ),
              const SizedBox(height: 4),
              Text('سورة ${QuranData.surah(ayah.s).nameAr} • آية ${ayah.a}',
                  style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

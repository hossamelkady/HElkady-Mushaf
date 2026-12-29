import 'package:flutter/material.dart';

import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

/// A khatma plan: a start date, a daily portion in pages, and today's wird.
class Wird {
  final int day, totalDays, startPage, endPage, currentPage;
  const Wird(this.day, this.totalDays, this.startPage, this.endPage, this.currentPage);

  bool get done => currentPage >= endPage;
  int get pagesLeft => (endPage - currentPage).clamp(0, 604);
  double get progress => (currentPage / 604).clamp(0.0, 1.0);
}

const int khatmaPages = 604;

/// First mushaf page of an ayah.
int pageOf(int surah, int ayah) {
  for (final a in QuranData.ofSurah(surah)) {
    if (a.a == ayah) return a.p;
  }
  return 1;
}

/// First ayah on a mushaf page, used to jump to the start of a wird.
Ayah? ayahAtPage(int page) {
  for (final a in QuranData.ayahs) {
    if (a.p == page) return a;
  }
  return null;
}

Wird? computeWird(Settings s, {DateTime? now}) {
  if (!s.khatmaEnabled.value) return null;
  final perDay = s.khatmaPages.value.clamp(1, 604);
  final totalDays = (khatmaPages / perDay).ceil();
  final start = DateTime.tryParse(s.khatmaStart.value) ?? DateTime.now();
  final today = now ?? DateTime.now();
  final diff = DateTime(today.year, today.month, today.day)
      .difference(DateTime(start.year, start.month, start.day))
      .inDays;
  final day = (diff < 0 ? 0 : diff).clamp(0, totalDays - 1) + 1;
  final startPage = ((day - 1) * perDay + 1).clamp(1, khatmaPages);
  final endPage = (startPage + perDay - 1).clamp(1, khatmaPages);
  final last = s.lastRead;
  var currentPage = startPage;
  if (last != null) {
    final parts = last.split(':');
    if (parts.length == 2) {
      currentPage = pageOf(int.parse(parts[0]), int.parse(parts[1]));
    }
  }
  return Wird(day, totalDays, startPage, endPage, currentPage);
}

/// «ورد اليوم» card shown at the top of the mushaf index.
class WirdCard extends StatelessWidget {
  final Settings settings;
  const WirdCard({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final wird = computeWird(settings);
    if (wird == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.flag, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Text('ورد اليوم — يوم ${wird.day} من ${wird.totalDays}',
                    style: theme.textTheme.titleSmall),
                const Spacer(),
                Text(wird.done ? 'تم ✓' : 'فاضل ${wird.pagesLeft} صفحة',
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: wird.progress, minHeight: 6, borderRadius: BorderRadius.circular(3)),
            const SizedBox(height: 4),
            Text('صفحة ${wird.startPage} إلى ${wird.endPage} • إنت في صفحة ${wird.currentPage}',
                style: theme.textTheme.bodySmall),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text(wird.done ? 'ابدأ ورد اليوم' : 'افتح ورد اليوم'),
                onPressed: () {
                  final ayah = ayahAtPage(wird.done ? wird.startPage : wird.currentPage);
                  if (ayah == null) return;
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ReadingPage(
                          settings: settings, surahId: ayah.s, initialAyah: ayah.a)));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

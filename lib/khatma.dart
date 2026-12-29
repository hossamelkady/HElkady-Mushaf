import 'package:flutter/material.dart';

import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

/// A khatma plan: a start date, a daily portion in pages, an optional end date
/// and an optional weekly rest day, plus today's wird.
class Wird {
  final int day, totalDays, perDay, startPage, endPage, currentPage, expectedPage;
  final bool restToday;
  const Wird({
    required this.day,
    required this.totalDays,
    required this.perDay,
    required this.startPage,
    required this.endPage,
    required this.currentPage,
    required this.expectedPage,
    required this.restToday,
  });

  bool get done => !restToday && currentPage >= endPage;
  int get pagesLeft => (endPage - currentPage).clamp(0, khatmaPages);
  /// Pages behind the plan as of today, 0 when on time or ahead.
  int get deficit => restToday ? 0 : (expectedPage - currentPage).clamp(0, khatmaPages);
  double get progress => (currentPage / khatmaPages).clamp(0.0, 1.0);
}

const int khatmaPages = 604;

const Map<int, String> khatmaWeekdays = {
  1: 'الاثنين',
  2: 'الثلاثاء',
  3: 'الأربعاء',
  4: 'الخميس',
  5: 'الجمعة',
  6: 'السبت',
  7: 'الأحد',
};

/// The daily portion of a plan: either from the weekly rest day plus an end
/// date, or from the pages-per-day the reader picked.
class KhatmaPlan {
  final int perDay, totalDays;
  final bool fromEndDate;
  const KhatmaPlan(this.perDay, this.totalDays, this.fromEndDate);
}

/// Reading days (start and end included), skipping the weekly rest day.
int _activeDays(DateTime from, DateTime to, int restDay) {
  var n = 0;
  var d = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  while (!d.isAfter(end)) {
    if (!(restDay > 0 && d.weekday == restDay)) n++;
    d = d.add(const Duration(days: 1));
  }
  return n;
}

KhatmaPlan khatmaPlan(Settings s, {DateTime? now}) {
  final startRaw = DateTime.tryParse(s.khatmaStart.value) ?? (now ?? DateTime.now());
  final start = DateTime(startRaw.year, startRaw.month, startRaw.day);
  final rest = s.khatmaRestDay.value;
  final endRaw = s.khatmaEnd.value;
  final endParsed = endRaw.isEmpty ? null : DateTime.tryParse(endRaw);
  if (endParsed != null) {
    final end = DateTime(endParsed.year, endParsed.month, endParsed.day);
    if (!end.isBefore(start)) {
      final days = _activeDays(start, end, rest).clamp(1, khatmaPages);
      final perDay = (khatmaPages / days).ceil().clamp(1, khatmaPages);
      return KhatmaPlan(perDay, (khatmaPages / perDay).ceil(), true);
    }
  }
  final perDay = s.khatmaPages.value.clamp(1, khatmaPages);
  return KhatmaPlan(perDay, (khatmaPages / perDay).ceil(), false);
}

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
  final today = now ?? DateTime.now();
  final todayDay = DateTime(today.year, today.month, today.day);
  final startRaw = DateTime.tryParse(s.khatmaStart.value) ?? today;
  final start = DateTime(startRaw.year, startRaw.month, startRaw.day);
  final plan = khatmaPlan(s, now: today);
  final rest = s.khatmaRestDay.value;
  final restToday = rest > 0 && todayDay.weekday == rest;
  final doneDays = _activeDays(start, todayDay.subtract(const Duration(days: 1)), rest);
  var readingDay = doneDays + 1;
  if (readingDay > plan.totalDays) readingDay = plan.totalDays;
  if (readingDay < 1) readingDay = 1;
  final startPage = ((readingDay - 1) * plan.perDay + 1).clamp(1, khatmaPages);
  final endPage = (startPage + plan.perDay - 1).clamp(1, khatmaPages);
  final last = s.lastRead;
  var currentPage = startPage;
  if (last != null) {
    final parts = last.split(':');
    if (parts.length == 2) {
      currentPage = pageOf(int.parse(parts[0]), int.parse(parts[1]));
    }
  }
  return Wird(
    day: readingDay,
    totalDays: plan.totalDays,
    perDay: plan.perDay,
    startPage: startPage,
    endPage: endPage,
    currentPage: currentPage,
    expectedPage: startPage,
    restToday: restToday,
  );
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
                Expanded(
                  child: Text(
                      wird.restToday
                          ? 'يوم راحة — يوم ${wird.day} من ${wird.totalDays}'
                          : 'ورد اليوم — يوم ${wird.day} من ${wird.totalDays}',
                      style: theme.textTheme.titleSmall),
                ),
                Text(wird.done ? 'تم ✓' : 'فاضل ${wird.pagesLeft} صفحة',
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
                value: wird.progress, minHeight: 6, borderRadius: BorderRadius.circular(3)),
            const SizedBox(height: 4),
            Text(
                'صفحة ${wird.startPage} إلى ${wird.endPage} • ${wird.perDay} صفحة في اليوم • إنت في صفحة ${wird.currentPage}',
                style: theme.textTheme.bodySmall),
            if (wird.restToday)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('مفيش ورد النهاردة — بكرة تبدأ من صفحة ${wird.startPage}',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary)),
              )
            else if (wird.deficit > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('متأخر بـ ${wird.deficit} صفحة عن الخطة — عوّضهم النهاردة',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              ),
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

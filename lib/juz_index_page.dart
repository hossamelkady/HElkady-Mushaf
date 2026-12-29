import 'package:flutter/material.dart';

import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

/// فهرس الأجزاء والأرباع للانتقال السريع.
class JuzIndexPage extends StatefulWidget {
  final Settings settings;
  const JuzIndexPage({super.key, required this.settings});

  @override
  State<JuzIndexPage> createState() => _JuzIndexPageState();
}

class _JuzIndexPageState extends State<JuzIndexPage> {
  bool _quarters = false;

  void _open(int page) {
    Ayah? target;
    for (final a in QuranData.ayahs) {
      if (a.p == page) {
        target = a;
        break;
      }
    }
    if (target == null) return;
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReadingPage(
            settings: widget.settings, surahId: target!.s, initialAyah: target.a)));
  }

  @override
  Widget build(BuildContext context) {
    final juzPages = <int>[];
    final quarterPages = <int>[];
    final seenJuz = <int>{};
    final seenQuarter = <int>{};
    for (final a in QuranData.ayahs) {
      if (seenJuz.add(a.j)) juzPages.add(a.p);
    }
    for (final a in QuranData.ayahs) {
      if (a.p % 5 == 1 && seenQuarter.add(a.p)) quarterPages.add(a.p);
    }
    final pages = _quarters ? quarterPages : juzPages;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأجزاء والأرباع'),
        actions: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('أجزاء')),
              ButtonSegment(value: true, label: Text('أرباع')),
            ],
            selected: {_quarters},
            onSelectionChanged: (s) => setState(() => _quarters = s.first),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView.separated(
        itemCount: pages.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final page = pages[i];
          Ayah? first;
          for (final a in QuranData.ayahs) {
            if (a.p == page) {
              first = a;
              break;
            }
          }
          final surah = first == null ? '' : QuranData.surah(first.s).nameAr;
          return ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(_quarters ? 'الربع ${i + 1}' : 'الجزء ${i + 1}'),
            subtitle: Text(first == null
                ? 'صفحة $page'
                : 'يبدأ من سورة $surah آية ${first.a} • صفحة $page'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _open(page),
          );
        },
      ),
    );
  }
}

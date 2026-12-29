import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'audio.dart';
import 'ayah_sheet.dart';
import 'data.dart';
import 'settings.dart';
import 'sources_page.dart';

class ReadingPage extends StatefulWidget {
  final Settings settings;
  final int surahId;
  final int? initialAyah;
  const ReadingPage({super.key, required this.settings, required this.surahId, this.initialAyah});

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends State<ReadingPage> {
  final ItemScrollController _scrollController = ItemScrollController();
  final List<TapGestureRecognizer> _recognizers = [];
  List<List<Ayah>> _pages = [];

  @override
  void initState() {
    super.initState();
    final ayahs = QuranData.ofSurah(widget.surahId);
    final map = <int, List<Ayah>>{};
    for (final a in ayahs) {
      map.putIfAbsent(a.p, () => []).add(a);
    }
    _pages = map.values.toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialAyah != null) {
        final idx = _pages.indexWhere((pg) => pg.any((a) => a.a == widget.initialAyah));
        if (idx >= 0 && _scrollController.isAttached) _scrollController.jumpTo(index: idx);
      }
      if (ayahs.isNotEmpty) {
        widget.settings.setLastRead(widget.surahId, widget.initialAyah ?? ayahs.first.a);
      }
    });
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _showAyahSheet(Ayah ayah) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scroll) =>
            AyahSheet(settings: widget.settings, ayah: ayah, scrollController: scroll),
      ),
    );
  }

  Widget _surahHeader(BuildContext context) {
    final s = QuranData.surah(widget.surahId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Text('سُورَةُ ${s.nameAr}',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'KfgqpcHafs', fontSize: 30, color: Theme.of(context).colorScheme.primary)),
          Text('${s.revelation} • ${s.ayahs} آية', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = QuranData.surah(widget.surahId);
    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${s.nameAr}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'المصادر والحقوق',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SourcesPage())),
          ),
        ],
      ),
      bottomNavigationBar: ValueListenableBuilder<String?>(
        valueListenable: Recitation.current,
        builder: (context, playing, _) {
          if (playing == null) return const SizedBox.shrink();
          final parts = playing.split(':');
          final surah = QuranData.surah(int.parse(parts[0]));
          return Material(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: SafeArea(
              top: false,
              child: ListTile(
                leading: const Icon(Icons.graphic_eq),
                title: Text('تلاوة: ${surah.nameAr} — آية ${parts[1]}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: const Text(Recitation.reciter, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.stop_circle_outlined),
                  tooltip: 'إيقاف',
                  onPressed: () => Recitation.stop(),
                ),
              ),
            ),
          );
        },
      ),
      body: ValueListenableBuilder<double>(
        valueListenable: widget.settings.fontSize,
        builder: (context, size, _) => ScrollablePositionedList.builder(
          itemScrollController: _scrollController,
          itemCount: _pages.length,
          itemBuilder: (context, i) {
            final ayahs = _pages[i];
            final spans = <TextSpan>[];
            for (final a in ayahs) {
              final rec = TapGestureRecognizer()..onTap = () => _showAyahSheet(a);
              _recognizers.add(rec);
              spans.add(TextSpan(text: '${a.t} ', recognizer: rec));
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (i == 0) ...[
                    _surahHeader(context),
                    if (widget.surahId != 1 && widget.surahId != 9)
                      Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontFamily: 'KfgqpcHafs', fontSize: size, height: 2, color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 8),
                  ],
                  Text.rich(
                    TextSpan(
                      style: TextStyle(fontFamily: 'KfgqpcHafs', fontSize: size, height: 2.1, color: Theme.of(context).colorScheme.onSurface),
                      children: spans,
                    ),
                    textAlign: TextAlign.justify,
                    textDirection: TextDirection.rtl,
                  ),
                  const SizedBox(height: 4),
                  Center(child: Text('صفحة ${ayahs.first.p}', style: Theme.of(context).textTheme.bodySmall)),
                  const Divider(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

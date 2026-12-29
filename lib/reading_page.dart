import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'audio.dart';
import 'ayah_sheet.dart';
import 'data.dart';
import 'mini_player.dart';
import 'mushaf_pages.dart';
import 'mushaf_pages_view.dart';
import 'offline_sheet.dart';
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
  final Set<String> _revealed = {};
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
        if (idx >= 0 && _scrollController.isAttached) {
          final wide = MediaQuery.sizeOf(context).width >= 700;
          _scrollController.jumpTo(index: wide ? idx ~/ 2 : idx);
        }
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
              style: TextStyle(
                  fontFamily: widget.settings.fontFamily.value,
                  fontSize: 30,
                  color: Theme.of(context).colorScheme.primary)),
          Text('${s.revelation} • ${s.ayahs} آية', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  /// One mushaf page: the ayahs as one justified block, tap an ayah for its
  /// translation, tafsir and recitation.
  Widget _pageBlock(BuildContext context, List<Ayah> ayahs, int pageIndex, double size) {
    final spans = <TextSpan>[];
    final playing = Recitation.current.value;
    final mark = Theme.of(context).colorScheme.primary.withAlpha(38);
    final hifz = widget.settings.hifzMode.value;
    for (final a in ayahs) {
      final key = '${widget.surahId}:${a.a}';
      // In memorisation mode the ayah is hidden until the reader taps it.
      if (hifz && !_revealed.contains(key)) {
        final reveal = TapGestureRecognizer()..onTap = () => setState(() => _revealed.add(key));
        _recognizers.add(reveal);
        spans.add(TextSpan(
          text: '\uFD3E${a.a}\uFD3F ',
          recognizer: reveal,
          style: TextStyle(backgroundColor: mark, color: Theme.of(context).colorScheme.primary),
        ));
        continue;
      }
      final rec = TapGestureRecognizer()..onTap = () => _showAyahSheet(a);
      _recognizers.add(rec);
      spans.add(TextSpan(
        text: '${a.t} ',
        recognizer: rec,
        // The ayah being recited right now is tinted so the eye can follow.
        style: playing == key ? TextStyle(backgroundColor: mark) : null,
      ));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pageIndex == 0) ...[
            _surahHeader(context),
            if (widget.surahId != 1 && widget.surahId != 9)
              Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: widget.settings.fontFamily.value,
                      fontSize: size,
                      height: widget.settings.lineHeight.value,
                      color: Theme.of(context).colorScheme.primary)),
            const SizedBox(height: 8),
          ],
          Text.rich(
            TextSpan(
              style: TextStyle(
                  fontFamily: widget.settings.fontFamily.value,
                  fontSize: size,
                  height: widget.settings.lineHeight.value,
                  color: Theme.of(context).colorScheme.onSurface),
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
  }

  @override
  Widget build(BuildContext context) {
    final s = QuranData.surah(widget.surahId);
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final perItem = wide ? 2 : 1;
    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${s.nameAr}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.play_arrow),
            tooltip: 'تشغيل السورة',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await Recitation.playSurah(widget.surahId);
              } on RecitationError catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(e.message)));
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.download_for_offline_outlined),
            tooltip: 'تحميل السورة للاستماع أوفلاين',
            onPressed: () => showModalBottomSheet(
              context: context,
              showDragHandle: true,
              builder: (_) => OfflineSheet(
                surahId: widget.surahId,
                reciterId: widget.settings.reciter.value,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.auto_stories_outlined),
            tooltip: 'المصحف بالصفحات المطبوعة',
            onPressed: () async {
              await MushafPages.load();
              final page = MushafPages.pageOf(
                  widget.surahId, widget.initialAyah ?? QuranData.ofSurah(widget.surahId).first.a);
              if (!context.mounted) return;
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MushafPagesView(settings: widget.settings, initialPage: page)));
            },
          ),
          IconButton(
            icon: Icon(widget.settings.hifzMode.value ? Icons.visibility_off : Icons.visibility),
            tooltip: widget.settings.hifzMode.value ? 'إظهار الآيات' : 'وضع الحفظ',
            onPressed: () async {
              await widget.settings.setHifzMode(!widget.settings.hifzMode.value);
              setState(() => _revealed.clear());
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'المصادر والحقوق',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SourcesPage())),
          ),
        ],
      ),
      bottomNavigationBar: MiniPlayer(settings: widget.settings),
      body: AnimatedBuilder(
        animation: Listenable.merge([
          widget.settings.fontSize,
          widget.settings.lineHeight,
          widget.settings.fontFamily,
          Recitation.current,
          widget.settings.hifzMode,
        ]),
        builder: (context, _) {
          final size = widget.settings.fontSize.value;
          return ScrollablePositionedList.builder(
            itemScrollController: _scrollController,
            itemCount: (_pages.length / perItem).ceil(),
            itemBuilder: (context, i) {
              final start = i * perItem;
              final blocks = <Widget>[];
              for (var k = 0; k < perItem; k++) {
                final idx = start + k;
                if (idx >= _pages.length) {
                  blocks.add(const Expanded(child: SizedBox.shrink()));
                  continue;
                }
                if (k > 0) blocks.add(const VerticalDivider(width: 1));
                blocks.add(Expanded(child: _pageBlock(context, _pages[idx], idx, size)));
              }
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: blocks);
            },
          );
        },
      ),
    );
  }
}

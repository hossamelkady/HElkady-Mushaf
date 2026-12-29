import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'ayah_sheet.dart';
import 'data.dart';
import 'mushaf_pages.dart';
import 'settings.dart';

/// The mushaf as it is printed: 604 pages, 15 lines each, page breaks and line
/// breaks kept, tapping any ayah opens its sheet.
class MushafPagesView extends StatefulWidget {
  final Settings settings;
  final int initialPage;
  const MushafPagesView({super.key, required this.settings, required this.initialPage});

  @override
  State<MushafPagesView> createState() => _MushafPagesViewState();
}

class _MushafPagesViewState extends State<MushafPagesView> {
  late final PageController _controller =
      PageController(initialPage: (widget.initialPage - 1).clamp(0, MushafPages.totalPages - 1));
  late int _page = widget.initialPage;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    MushafPages.load().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _jumpDialog() async {
    final controller = TextEditingController(text: '$_page');
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اذهب إلى صفحة'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'رقم الصفحة من ١ إلى ٦٠٤',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.of(context).pop(int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(int.tryParse(controller.text)),
            child: const Text('اذهب'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    final target = value.clamp(1, MushafPages.totalPages);
    if (_controller.hasClients) _controller.jumpToPage(target - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('صفحة $_page من ${MushafPages.totalPages}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.pin_outlined),
            tooltip: 'اذهب إلى صفحة',
            onPressed: _jumpDialog,
          ),
        ],
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : PageView.builder(
              controller: _controller,
              itemCount: MushafPages.totalPages,
              onPageChanged: (i) => setState(() => _page = i + 1),
              itemBuilder: (context, i) =>
                  _PageCanvas(settings: widget.settings, layout: MushafPages.pages[i]),
            ),
    );
  }
}

class _PageCanvas extends StatefulWidget {
  final Settings settings;
  final PageLayout layout;
  const _PageCanvas({required this.settings, required this.layout});

  @override
  State<_PageCanvas> createState() => _PageCanvasState();
}

class _PageCanvasState extends State<_PageCanvas> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _open(int s, int a) {
    final ayah = QuranData.ofSurah(s).firstWhere((x) => x.a == a,
        orElse: () => QuranData.ofSurah(s).first);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = widget.settings.fontSize.value;
    final lines = widget.layout.lines;
    return LayoutBuilder(
      builder: (context, c) {
        final lineHeight = c.maxHeight / (lines.length + 0.6);
        final base = TextStyle(
          fontFamily: widget.settings.fontFamily.value,
          fontSize: (lineHeight * 0.62).clamp(11.0, 34.0) * (size / 24).clamp(0.75, 1.5),
          height: 1.25,
          color: theme.colorScheme.onSurface,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in lines)
                Expanded(
                  child: SizedBox(
                    height: lineHeight,
                    child: _line(context, line, base, theme),
                  ),
                ),
              SizedBox(
                height: lineHeight * 0.6,
                child: Center(
                  child: Text('${widget.layout.n}',
                      style: theme.textTheme.bodySmall?.copyWith(letterSpacing: 2)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _line(BuildContext context, PageLine line, TextStyle base, ThemeData theme) {
    if (line.type == 'h') {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withAlpha(28),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(line.header,
              style: base.copyWith(color: theme.colorScheme.primary, fontSize: base.fontSize! * 0.85)),
        ),
      );
    }
    if (line.type == 'b') {
      return Center(
        child: Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
            style: base.copyWith(color: theme.colorScheme.primary, fontSize: base.fontSize! * 0.85)),
      );
    }
    final spans = <TextSpan>[];
    for (final seg in line.segs) {
      final rec = TapGestureRecognizer()..onTap = () => _open(seg.s, seg.a);
      _recognizers.add(rec);
      spans.add(TextSpan(text: '${seg.text} ', recognizer: rec));
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.center,
      child: Text.rich(
        TextSpan(style: base, children: spans),
        textDirection: TextDirection.rtl,
        softWrap: false,
        textAlign: TextAlign.center,
      ),
    );
  }
}

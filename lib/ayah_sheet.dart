import 'package:flutter/material.dart';

import 'audio.dart';
import 'content.dart';
import 'data.dart';
import 'settings.dart';
import 'share_ayah.dart';
import 'sources_page.dart';

/// Bottom sheet shown when the reader taps an ayah: the ayah itself, bookmark
/// and recitation controls, then the selected translation and tafsir, each
/// with its source line.
class AyahSheet extends StatefulWidget {
  final Settings settings;
  final Ayah ayah;
  final ScrollController? scrollController;
  const AyahSheet({super.key, required this.settings, required this.ayah, this.scrollController});

  @override
  State<AyahSheet> createState() => _AyahSheetState();
}

class _AyahSheetState extends State<AyahSheet> {
  late bool _bookmarked = widget.settings.isBookmarked(widget.ayah.s, widget.ayah.a);

  void _showFootnotes(List<Footnote> notes) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('هوامش الآية'),
        content: SizedBox(
          width: 420,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: notes.length,
            separatorBuilder: (_, __) => const Divider(height: 16),
            itemBuilder: (context, i) => Text('${notes[i].n}. ${notes[i].text}',
                style: const TextStyle(fontSize: 14, height: 1.7)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  Future<void> _editNote() async {
    final ayah = widget.ayah;
    final controller = TextEditingController(text: widget.settings.note(ayah.s, ayah.a) ?? '');
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ملاحظة على ${QuranData.surah(ayah.s).nameAr} — آية ${ayah.a}',
            style: const TextStyle(fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'اكتب ملاحظتك على الآية...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop('__delete__'),
              child: const Text('حذف')),
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('حفظ')),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    await widget.settings.setNote(ayah.s, ayah.a, saved == '__delete__' ? '' : saved);
    if (mounted) setState(() {});
  }

  Future<void> _play() async {
    try {
      await Recitation.toggle(widget.ayah.s, widget.ayah.a);
    } on RecitationError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ayah = widget.ayah;
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(ayah.t,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'KfgqpcHafs',
                fontSize: 24,
                height: 2,
                color: Theme.of(context).colorScheme.primary)),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
              label: Text(_bookmarked ? 'إزالة العلامة' : 'حفظ علامة'),
              onPressed: () async {
                await widget.settings.toggleBookmark(ayah.s, ayah.a);
                if (mounted) setState(() => _bookmarked = !_bookmarked);
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.ios_share),
              label: const Text('مشاركة كصورة'),
              onPressed: () => shareAyahAsImage(context, ayah, widget.settings),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: Recitation.current,
              builder: (context, playing, _) {
                final isPlaying = playing == '${ayah.s}:${ayah.a}';
                return TextButton.icon(
                  icon: Icon(isPlaying ? Icons.stop_circle_outlined : Icons.play_circle_outline),
                  label: Text(isPlaying ? 'إيقاف التلاوة' : 'تلاوة الآية'),
                  onPressed: _play,
                );
              },
            ),
          ],
        ),
        ValueListenableBuilder<Map<String, String>>(
          valueListenable: widget.settings.notes,
          builder: (context, _, __) {
            final note = widget.settings.note(ayah.s, ayah.a);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: TextButton.icon(
                    icon: Icon(note == null ? Icons.note_add_outlined : Icons.edit_note),
                    label: Text(note == null ? 'أضف ملاحظة' : 'تعديل الملاحظة'),
                    onPressed: _editNote,
                  ),
                ),
                if (note != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SelectableText(note, style: const TextStyle(fontSize: 15, height: 1.7)),
                  ),
              ],
            );
          },
        ),
        ValueListenableBuilder<int>(
          valueListenable: Recitation.repeat,
          builder: (context, count, _) => Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            children: [
              const Text('تكرار للحفظ:'),
              for (final n in [1, 3, 5, 10])
                ChoiceChip(
                  label: Text(n == 1 ? 'مرة' : '$n مرات'),
                  selected: count == n,
                  onSelected: (_) => Recitation.repeat.value = n,
                ),
            ],
          ),
        ),
        const Divider(height: 24),
        ValueListenableBuilder<String>(
          valueListenable: widget.settings.translation,
          builder: (context, key, _) {
            final info = Translations.info(key);
            if (info == null) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('الترجمة — ${info.title}',
                    style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.start),
                const SizedBox(height: 8),
                FutureBuilder<Map<String, String>>(
                  future: Translations.ofSurah(info.key, ayah.s),
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final text = snap.data![ayah.a.toString()];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SelectableText(
                          text == null || text.isEmpty ? 'لا توجد ترجمة لهذه الآية.' : text,
                          textDirection:
                              info.direction == 'rtl' ? TextDirection.rtl : TextDirection.ltr,
                          textAlign: TextAlign.start,
                          style: const TextStyle(fontSize: 17, height: 1.9),
                        ),
                        const SizedBox(height: 6),
                        SourceLine(
                            'المصدر: ${Translations.sourceName} — ${info.title} v${info.version}'),
                      ],
                    );
                  },
                ),
                ValueListenableBuilder<String>(
                  valueListenable: widget.settings.translation,
                  builder: (context, key, _) => FutureBuilder<List<Footnote>>(
                    future: Translations.footnotesOf(key, ayah.s, ayah.a),
                    builder: (context, snap) {
                      final notes = snap.data ?? const <Footnote>[];
                      if (notes.isEmpty) return const SizedBox.shrink();
                      return Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          icon: const Icon(Icons.sticky_note_2_outlined),
                          label: Text('الهوامش (${notes.length})'),
                          onPressed: () => _showFootnotes(notes),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 28),
              ],
            );
          },
        ),
        ValueListenableBuilder<String>(
          valueListenable: widget.settings.tafsir,
          builder: (context, edition, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(Settings.tafsirNames[edition] ?? edition,
                  style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.start),
              const SizedBox(height: 8),
              FutureBuilder<Map<String, String>>(
                future: Tafsir.ofSurah(edition, ayah.s),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final text = snap.data![ayah.a.toString()];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SelectableText(
                        text == null || text.isEmpty ? 'لا يوجد تفسير لهذه الآية في هذا التفسير.' : text,
                        style: const TextStyle(fontSize: 17, height: 1.9),
                        textAlign: TextAlign.start,
                      ),
                      const SizedBox(height: 6),
                      SourceLine('المصدر: tafsir.app — ${Settings.tafsirNames[edition] ?? edition}'),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

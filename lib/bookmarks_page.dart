import 'package:flutter/material.dart';
import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

/// Two lists the reader builds while reading: saved ayahs, and ayahs they
/// wrote a note on.
class BookmarksPage extends StatefulWidget {
  final Settings settings;
  const BookmarksPage({super.key, required this.settings});

  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  void _open(int s, int a) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReadingPage(settings: widget.settings, surahId: s, initialAyah: a)));
  }

  String _ayahText(int s, int a) {
    final list = QuranData.ofSurah(s);
    for (final x in list) {
      if (x.a == a) return x.t;
    }
    return '';
  }

  Widget _empty(String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('العلامات والملاحظات'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.bookmark_border), text: 'العلامات'),
              Tab(icon: Icon(Icons.edit_note), text: 'الملاحظات'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ValueListenableBuilder<Map<String, String>>(
              valueListenable: widget.settings.notes,
              builder: (context, _, __) => _bookmarksList(),
            ),
            ValueListenableBuilder<Map<String, String>>(
              valueListenable: widget.settings.notes,
              builder: (context, notes, _) => _notesList(notes),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookmarksList() {
    final marks = widget.settings.bookmarks;
    if (marks.isEmpty) {
      return _empty('لا توجد علامات بعد.\nاضغط على أي آية أثناء القراءة ثم «حفظ علامة».');
    }
    return ListView.separated(
      itemCount: marks.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final parts = marks[i].split(':');
        final s = int.parse(parts[0]);
        final a = int.parse(parts[1]);
        return Dismissible(
          key: ValueKey('bm-${marks[i]}'),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Theme.of(context).colorScheme.errorContainer,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Icon(Icons.delete),
          ),
          onDismissed: (_) async {
            await widget.settings.toggleBookmark(s, a);
            setState(() {});
          },
          child: ListTile(
            title: Text(_ayahText(s, a),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'KfgqpcHafs', fontSize: 19)),
            subtitle: Text('سورة ${QuranData.surah(s).nameAr} • آية $a'),
            trailing: const Icon(Icons.bookmark),
            onTap: () => _open(s, a),
          ),
        );
      },
    );
  }

  Widget _notesList(Map<String, String> notes) {
    if (notes.isEmpty) {
      return _empty('لا توجد ملاحظات بعد.\nاضغط على أي آية أثناء القراءة ثم «أضف ملاحظة».');
    }
    final keys = notes.keys.toList()
      ..sort((x, y) {
        final a = x.split(':').map(int.parse).toList();
        final b = y.split(':').map(int.parse).toList();
        return a[0] == b[0] ? a[1].compareTo(b[1]) : a[0].compareTo(b[0]);
      });
    return ListView.separated(
      itemCount: keys.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final parts = keys[i].split(':');
        final s = int.parse(parts[0]);
        final a = int.parse(parts[1]);
        return ListTile(
          title: Text(notes[keys[i]]!, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text('سورة ${QuranData.surah(s).nameAr} • آية $a'),
          leading: const Icon(Icons.edit_note),
          onTap: () => _open(s, a),
        );
      },
    );
  }
}

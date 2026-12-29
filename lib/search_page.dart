import 'package:flutter/material.dart';

import 'content.dart';
import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

enum SearchScope { quran, tafsir, translation }

class _Hit {
  final int surah, ayah;
  final String snippet;
  const _Hit(this.surah, this.ayah, this.snippet);
}

class SearchPage extends StatefulWidget {
  final Settings settings;
  const SearchPage({super.key, required this.settings});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  SearchScope _scope = SearchScope.quran;
  List<_Hit> _results = [];
  bool _searched = false;
  bool _running = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final q = normAr(query);
    if (q.length < 2) {
      setState(() {
        _searched = true;
        _results = [];
      });
      return;
    }
    if (_scope == SearchScope.quran) {
      setState(() {
        _searched = true;
        _results = QuranData.ayahs
            .where((a) => normAr(a.e).contains(q) || normAr(a.t).contains(q))
            .take(200)
            .map((a) => _Hit(a.s, a.a, a.t))
            .toList();
      });
      return;
    }
    setState(() {
      _running = true;
      _searched = true;
      _results = [];
    });
    final hits = <_Hit>[];
    for (var s = 1; s <= 114 && hits.length < 200; s++) {
      final Map<String, String> map = _scope == SearchScope.tafsir
          ? await Tafsir.ofSurah(widget.settings.tafsir.value, s)
          : await Translations.ofSurah(widget.settings.translation.value, s);
      if (map.isEmpty) continue;
      final ayahs = QuranData.ofSurah(s);
      for (final a in ayahs) {
        final text = map[a.a.toString()];
        if (text == null || text.isEmpty) continue;
        if (normAr(text).contains(q)) {
          hits.add(_Hit(s, a.a, text));
          if (hits.length >= 200) break;
        }
      }
      if (mounted && s % 10 == 0) setState(() => _results = List.of(hits));
    }
    if (!mounted) return;
    setState(() {
      _results = hits;
      _running = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scopeLabel = switch (_scope) {
      SearchScope.quran => 'ابحث في آيات القرآن...',
      SearchScope.tafsir => 'ابحث جوه ${Settings.tafsirNames[widget.settings.tafsir.value] ?? 'التفسير'}...',
      SearchScope.translation => 'ابحث جوه ${Translations.info(widget.settings.translation.value)?.title ?? 'الترجمة'}...',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('البحث')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: SegmentedButton<SearchScope>(
              segments: const [
                ButtonSegment(value: SearchScope.quran, label: Text('القرآن')),
                ButtonSegment(value: SearchScope.tafsir, label: Text('التفسير')),
                ButtonSegment(value: SearchScope.translation, label: Text('الترجمة')),
              ],
              selected: {_scope},
              onSelectionChanged: (s) {
                setState(() {
                  _scope = s.first;
                  _results = [];
                  _searched = false;
                });
                if (_controller.text.length >= 2) _search(_controller.text);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: scopeLabel,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          _search('');
                        },
                      ),
              ),
              onChanged: _search,
            ),
          ),
          if (_running) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      _running
                          ? 'بيدور...'
                          : (_searched && _controller.text.length >= 2 ? 'لا توجد نتائج' : 'اكتب كلمة أو جزءاً من آية'),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  )
                : ListView.separated(
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final h = _results[i];
                      return ListTile(
                        dense: true,
                        title: Text(h.snippet, maxLines: 3, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, height: 1.8)),
                        subtitle: Text('سورة ${QuranData.surah(h.surah).nameAr} • آية ${h.ayah}'),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => ReadingPage(
                                settings: widget.settings, surahId: h.surah, initialAyah: h.ayah))),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

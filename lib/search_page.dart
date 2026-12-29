import 'package:flutter/material.dart';

import 'content.dart';
import 'data.dart';
import 'reading_page.dart';
import 'settings.dart';

enum SearchScope { quran, tafsir, translation }

class _Hit {
  final int surah, ayah;
  final String snippet;
  final String source;
  const _Hit(this.surah, this.ayah, this.snippet, this.source);
}

const int _maxHits = 300;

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
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Picks up where the last search left off.
    final last = widget.settings.lastSearch.value;
    if (last.isNotEmpty) {
      _controller.text = last;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(last));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Every edition searched in the current scope, as key → label.
  Map<String, String> _editions() {
    if (_scope == SearchScope.tafsir) {
      return Map<String, String>.from(Settings.tafsirNames);
    }
    return {for (final t in Translations.list) t.key: t.title};
  }

  Future<void> _search(String query) async {
    final q = normAr(query);
    _query = query.trim();
    await widget.settings.setLastSearch(_query);
    if (q.length < 2) {
      if (!mounted) return;
      setState(() {
        _searched = true;
        _results = [];
        _running = false;
      });
      return;
    }
    if (_scope == SearchScope.quran) {
      if (!mounted) return;
      setState(() {
        _searched = true;
        _running = false;
        _results = QuranData.ayahs
            .where((a) => normAr(a.e).contains(q) || normAr(a.t).contains(q))
            .take(_maxHits)
            .map((a) => _Hit(a.s, a.a, a.t, 'نص المصحف'))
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
    final editions = _editions();
    var stopped = false;
    for (final entry in editions.entries) {
      for (var s = 1; s <= 114; s++) {
        final map = _scope == SearchScope.tafsir
            ? await Tafsir.ofSurah(entry.key, s)
            : await Translations.ofSurah(entry.key, s);
        if (map.isEmpty) continue;
        for (final a in QuranData.ofSurah(s)) {
          final text = map[a.a.toString()];
          if (text == null || text.isEmpty) continue;
          if (normAr(text).contains(q)) {
            hits.add(_Hit(s, a.a, text, entry.value));
            if (hits.length >= _maxHits) {
              stopped = true;
              break;
            }
          }
        }
        if (stopped) break;
      }
      if (mounted) setState(() => _results = List.of(hits));
      if (stopped) break;
    }
    if (!mounted) return;
    setState(() {
      _results = hits;
      _running = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scopeLabel = switch (_scope) {
      SearchScope.quran => 'ابحث في آيات القرآن...',
      SearchScope.tafsir => 'ابحث في ${Settings.tafsirNames.length} تفاسير مع بعض...',
      SearchScope.translation => 'ابحث في ${Translations.list.length} ترجمات مع بعض...',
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
          if (_results.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                children: [
                  Text(
                    _results.length >= _maxHits
                        ? 'أول ${_results.length} نتيجة لـ«$_query»'
                        : '${_results.length} نتيجة لـ«$_query»',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      _running
                          ? 'بيدور...'
                          : (_searched && _controller.text.length >= 2
                              ? 'لا توجد نتائج'
                              : 'اكتب كلمة أو جزءاً من آية'),
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                : ListView.separated(
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final h = _results[i];
                      return ListTile(
                        dense: true,
                        title: Text(h.snippet,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, height: 1.8)),
                        subtitle: Text(
                            'سورة ${QuranData.surah(h.surah).nameAr} • آية ${h.ayah} • ${h.source}'),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => ReadingPage(
                                settings: widget.settings,
                                surahId: h.surah,
                                initialAyah: h.ayah))),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

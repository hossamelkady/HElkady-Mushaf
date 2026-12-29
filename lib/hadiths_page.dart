import 'package:flutter/material.dart';

import 'content.dart';
import 'sources_page.dart';

/// الأحاديث — HadeethEnc library, browsable by category with search.
class HadithsPage extends StatefulWidget {
  const HadithsPage({super.key});

  @override
  State<HadithsPage> createState() => _HadithsPageState();
}

class _HadithsPageState extends State<HadithsPage> {
  final TextEditingController _controller = TextEditingController();
  late final Future<void> _ready = Hadiths.load();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأحاديث'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'المصادر والحقوق',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SourcesPage())),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('تعذّر تحميل الأحاديث: ${snap.error}'));
          }
          final results = _query.trim().isEmpty ? const <Hadith>[] : Hadiths.search(_query);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'ابحث في نص الحديث',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _controller.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: _query.trim().isEmpty
                    ? _CategoryList(categories: Hadiths.roots(), count: Hadiths.all.length)
                    : _SearchResults(results: results),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  final List<HadithCategory> categories;
  final int count;
  const _CategoryList({required this.categories, required this.count});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: categories.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SourceLine(
                '$count حديثًا من ${Hadiths.sourceName} • ${Hadiths.categories.length} بابًا • نسخة ${Hadiths.generated}'),
          );
        }
        final c = categories[i - 1];
        return ListTile(
          title: Text(c.title),
          subtitle: Text('${c.count} حديثًا'),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => CategoryPage(categoryId: c.id))),
        );
      },
    );
  }
}

class _SearchResults extends StatelessWidget {
  final List<Hadith> results;
  const _SearchResults({required this.results});

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Center(child: Text('لا توجد نتائج', style: Theme.of(context).textTheme.bodyLarge));
    }
    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) => _HadithTile(hadith: results[i]),
    );
  }
}

class CategoryPage extends StatelessWidget {
  final String categoryId;
  const CategoryPage({super.key, required this.categoryId});

  @override
  Widget build(BuildContext context) {
    final category = Hadiths.category(categoryId);
    final subs = Hadiths.children(categoryId);
    final hadiths = Hadiths.inCategory(categoryId);
    return Scaffold(
      appBar: AppBar(title: Text(category?.title ?? 'باب')),
      body: ListView.separated(
        itemCount: subs.length + hadiths.length + (hadiths.isEmpty ? 0 : 1),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          if (i < subs.length) {
            final c = subs[i];
            return ListTile(
              title: Text(c.title),
              subtitle: Text('${c.count} حديثًا'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => CategoryPage(categoryId: c.id))),
            );
          }
          final j = i - subs.length;
          if (j == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: SourceLine('${hadiths.length} حديثًا في هذا الباب • ${Hadiths.sourceName}'),
            );
          }
          return _HadithTile(hadith: hadiths[j - 1]);
        },
      ),
    );
  }
}

class _HadithTile extends StatelessWidget {
  final Hadith hadith;
  const _HadithTile({required this.hadith});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(hadith.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hadith.grade.isNotEmpty || hadith.attribution.isNotEmpty)
            Text([hadith.grade, hadith.attribution].where((e) => e.isNotEmpty).join(' • ')),
          SourceLine('${Hadiths.sourceName} • رقم ${hadith.id}'),
        ],
      ),
      isThreeLine: true,
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => HadithPage(hadith: hadith))),
    );
  }
}

class HadithPage extends StatelessWidget {
  final Hadith hadith;
  const HadithPage({super.key, required this.hadith});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('حديث'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'المصادر والحقوق',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SourcesPage())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
        children: [
          Text(hadith.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          SelectableText(hadith.text,
              style: const TextStyle(fontSize: 18, height: 2)),
          if (hadith.grade.isNotEmpty || hadith.attribution.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                if (hadith.grade.isNotEmpty) Chip(label: Text(hadith.grade)),
                if (hadith.attribution.isNotEmpty) Chip(label: Text(hadith.attribution)),
              ],
            ),
          ],
          const Divider(height: 28),
          Text('الشرح', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          SelectableText(hadith.explanation, style: const TextStyle(fontSize: 16, height: 1.9)),
          if (hadith.hints.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('من الفوائد', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            for (final h in hadith.hints)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(child: Text(h, style: const TextStyle(fontSize: 15, height: 1.8))),
                  ],
                ),
              ),
          ],
          if (hadith.reference.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('التخريج والمراجع', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            SelectableText(hadith.reference, style: const TextStyle(fontSize: 14, height: 1.8)),
          ],
          const SizedBox(height: 18),
          SourceLine('المصدر: ${Hadiths.sourceName} — حديث رقم ${hadith.id}\n${Hadiths.sourceHome}'),
        ],
      ),
    );
  }
}

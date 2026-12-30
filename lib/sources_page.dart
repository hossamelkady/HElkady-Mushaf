import 'package:flutter/material.dart';

import 'audio.dart';
import 'content.dart';
import 'mushaf_pages.dart';
import 'settings.dart';

/// «المصادر والحقوق» — every source the app shows content from, with its
/// version and licence note. Required by QuranEnc and HadeethEnc.
class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المصادر والحقوق')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _Section(
            title: 'نص القرآن الكريم',
            rows: [
              _Row('النص', 'النص الرقمي الرسمي لمجمع الملك فهد لطباعة المصحف الشريف، رواية حفص عن عاصم.'),
              _Row('الخط', 'KFGQPC Uthmanic Script HAFS من مجمع الملك فهد، مرخّص للاستخدام والتوزيع دون تعديل أو بيع.'),
              _Row('الموقع', 'https://qurancomplex.gov.sa'),
            ],
          ),
          const _Section(
            title: 'IslamHouse — إسلام هاوس',
            rows: [
              _Row('الجهة',
                  'موقع IslamHouse لنشر المحتوى الإسلامي بلغات كثيرة، ومنه تُنشر نسخ QuranEnc وHadeethEnc.'),
              _Row('الإشراف',
                  'QuranEnc وHadeethEnc بإشراف جمعية الدعوة بالربوة وجمعية خدمة المحتوى الإسلامي باللغات.'),
              _Row('الموقع', 'https://islamhouse.com/ar/'),
            ],
          ),
          _Section(
            title: 'ترجمات معاني القرآن — ${Translations.sourceName}',
            rows: [
              const _Row('المصدر', Translations.licenseNote),
              for (final t in Translations.list)
                _Row(_languageName(t.language), '${t.title}\nالإصدار v${t.version} • ${t.ayat} آية\n${t.url}'),
              const _Row('الموقع', '${Translations.sourceHome}\n${Translations.sourceUrl}'),
            ],
          ),
          _Section(
            title: 'التفاسير',
            rows: [
              _Row('التفاسير المضمّنة',
                  '${Settings.tafsirNames.values.join(' • ')}\nمصدر الملفات: tafsir.app — تُعرض كما وردت في المصدر.'),
              const _Row('الموقع', 'https://tafsir.app'),
            ],
          ),
          _Section(
            title: 'الأحاديث — ${Hadiths.sourceName}',
            rows: [
              const _Row('المصدر', Hadiths.licenseNote),
              _Row('المحتوى',
                  '${Hadiths.count} حديثًا في ${Hadiths.categoryCount} بابًا${Hadiths.generated.isEmpty ? '' : ' • نسخة المحتوى: ${Hadiths.generated}'}'),
              const _Row('الموقع', '${Hadiths.sourceHome}\n${Hadiths.sourceUrl}'),
            ],
          ),
          _Section(
            title: 'التلاوة الصوتية',
            rows: [
              for (final r in Recitation.reciters) _Row(r.name, '${r.quality} • ${Recitation.sourceName}'),
              const _Row('المصدر', Recitation.licenseNote),
              const _Row('الموقع',
                  '${Recitation.sourceUrl}\nمثال: https://everyayah.com/data/Husary_64kbps/001001.mp3'),
            ],
          ),
          const _Section(
            title: 'تخطيط الصفحات',
            rows: [
              _Row('المصدر', MushafPages.credit),
              _Row('الموقع', MushafPages.sourceUrl),
            ],
          ),
          const _Section(
            title: 'حقوق التطبيق',
            rows: [
              _Row('التطبيق',
                  'HElkady-Mushaf — تطبيق مصحف إلكتروني. الكود والتصميم للتطبيق، ومحتوى المصادر يخصّ أصحابها كما هو موضّح أعلاه.'),
              _Row('الخصوصية',
                  'لا إعلانات، ولا جمع بيانات، ولا تتبّع. كل المحتوى يعمل بدون إنترنت ما عدا التلاوة الصوتية.'),
              _Row('سياسة الخصوصية',
                  'التطبيق لا يجمع بيانات ولا حسابات ولا تتبّع. النص الكامل: '
                  'https://github.com/hossamelkady/HElkady-Mushaf/blob/main/PRIVACY.md'),
              _Row('المراجعة',
                  'يُنصح بمراجعة النص والترجمات من متخصص معتمد قبل الاعتماد عليها في النشر الرسمي.'),
            ],
          ),
        ],
      ),
    );
  }
}

const _languageNames = {
  'en': 'الإنجليزية',
  'fr': 'الفرنسية',
  'es': 'الإسبانية',
  'de': 'الألمانية',
  'tr': 'التركية',
  'ur': 'الأردية',
};

String _languageName(String iso) => _languageNames[iso] ?? iso.toUpperCase();

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _Section({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.primary)),
          const SizedBox(height: 6),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String body;
  const _Row(this.label, this.body);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          SelectableText(body, style: const TextStyle(fontSize: 13, height: 1.7)),
        ],
      ),
    );
  }
}

/// One-line source caption shown under a translation, tafsir or hadith.
class SourceLine extends StatelessWidget {
  final String text;
  const SourceLine(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.5,
            ));
  }
}

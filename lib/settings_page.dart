import 'package:flutter/material.dart';

import 'audio.dart';
import 'content.dart';
import 'settings.dart';
import 'sources_page.dart';

class SettingsPage extends StatelessWidget {
  final Settings settings;
  const SettingsPage({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('التفسير', style: Theme.of(context).textTheme.titleMedium),
          ValueListenableBuilder<String>(
            valueListenable: settings.tafsir,
            builder: (context, current, _) => Column(
              children: Settings.tafsirNames.entries
                  .map((e) => RadioListTile<String>(
                        value: e.key,
                        groupValue: current,
                        title: Text(e.value),
                        onChanged: (v) => settings.setTafsir(v!),
                      ))
                  .toList(),
            ),
          ),
          const Divider(height: 32),
          Text('الترجمة تحت الآية', style: Theme.of(context).textTheme.titleMedium),
          Text('ترجمات معاني القرآن من QuranEnc، كل ترجمة بإصدارها المثبّت.',
              style: Theme.of(context).textTheme.bodySmall),
          ValueListenableBuilder<String>(
            valueListenable: settings.translation,
            builder: (context, current, _) => Column(
              children: [
                RadioListTile<String>(
                  value: '',
                  groupValue: current,
                  title: const Text('بدون ترجمة'),
                  onChanged: (v) => settings.setTranslation(v!),
                ),
                ...Translations.list.map((t) => RadioListTile<String>(
                      value: t.key,
                      groupValue: current,
                      title: Text(t.title),
                      subtitle: Text('الإصدار v${t.version}'),
                      onChanged: (v) => settings.setTranslation(v!),
                    )),
              ],
            ),
          ),
          const Divider(height: 32),
          Text('القارئ', style: Theme.of(context).textTheme.titleMedium),
          Text('التلاوات من مجموعة EveryAyah المجانية، وتُبثّ عند الطلب.',
              style: Theme.of(context).textTheme.bodySmall),
          ValueListenableBuilder<String>(
            valueListenable: settings.reciter,
            builder: (context, current, _) => Column(
              children: Recitation.reciters
                  .map((r) => RadioListTile<String>(
                        value: r.id,
                        groupValue: current,
                        title: Text(r.name),
                        subtitle: Text(r.quality),
                        onChanged: (v) async {
                          await settings.setReciter(v!);
                          await Recitation.setReciter(v);
                        },
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Text('طريقة التشغيل', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          ValueListenableBuilder<String>(
            valueListenable: settings.audioMode,
            builder: (context, mode, _) => SegmentedButton<String>(
              segments: Recitation.modes.entries
                  .map((e) => ButtonSegment(value: e.key, label: Text(e.value)))
                  .toList(),
              selected: {mode},
              onSelectionChanged: (s) => settings.setAudioMode(s.first),
            ),
          ),
          const Divider(height: 32),
          Text('حجم خط المصحف', style: Theme.of(context).textTheme.titleMedium),
          ValueListenableBuilder<double>(
            valueListenable: settings.fontSize,
            builder: (context, size, _) => Column(
              children: [
                Slider(
                  value: size,
                  min: 18,
                  max: 40,
                  divisions: 11,
                  label: size.round().toString(),
                  onChanged: (v) => settings.setFontSize(v),
                ),
                Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'KfgqpcHafs', fontSize: size, height: 1.8)),
              ],
            ),
          ),
          const Divider(height: 32),
          Text('المظهر', style: Theme.of(context).textTheme.titleMedium),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: settings.themeMode,
            builder: (context, mode, _) => SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('تلقائي'), icon: Icon(Icons.brightness_auto)),
                ButtonSegment(value: ThemeMode.light, label: Text('فاتح'), icon: Icon(Icons.light_mode)),
                ButtonSegment(value: ThemeMode.dark, label: Text('داكن'), icon: Icon(Icons.dark_mode)),
              ],
              selected: {mode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
          const Divider(height: 32),
          Text('عن التطبيق', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.gavel),
              title: const Text('المصادر والحقوق'),
              subtitle: const Text('QuranEnc • HadeethEnc • IslamHouse • مجمع الملك فهد • التلاوة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const SourcesPage())),
            ),
          ),
          const SizedBox(height: 12),
          const SelectableText(
            'HElkady-Mushaf v1.1.1\n\n'
            'تطبيق مصحف إلكتروني برواية حفص، يعمل بدون إنترنت، بلا إعلانات وبلا جمع بيانات.\n'
            'التلاوة الصوتية تُبثّ عند الطلب من الإنترنت.',
            style: TextStyle(fontSize: 13, height: 1.8),
          ),
        ],
      ),
    );
  }
}

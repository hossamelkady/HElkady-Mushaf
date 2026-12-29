import 'package:flutter/material.dart';

import 'audio.dart';
import 'content.dart';
import 'settings.dart';
import 'khatma.dart';
import 'sources_page.dart';
import 'theme.dart';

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
          Text('الخط المصحفي', style: Theme.of(context).textTheme.titleMedium),
          ValueListenableBuilder<String>(
            valueListenable: settings.fontFamily,
            builder: (context, current, _) => Column(
              children: MushafFonts.all.entries
                  .map((e) => RadioListTile<String>(
                        value: e.key,
                        groupValue: current,
                        title: Text(e.value, style: TextStyle(fontFamily: e.key, fontSize: 20)),
                        onChanged: (v) => settings.setFontFamily(v!),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 4),
          Text('المسافة بين السطور', style: Theme.of(context).textTheme.titleMedium),
          ValueListenableBuilder<double>(
            valueListenable: settings.lineHeight,
            builder: (context, lh, _) => Column(
              children: [
                Slider(
                  value: lh,
                  min: 1.6,
                  max: 3.0,
                  divisions: 14,
                  label: lh.toStringAsFixed(1),
                  onChanged: (v) => settings.setLineHeight(v),
                ),
                Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: settings.fontFamily.value, fontSize: 22, height: lh)),
              ],
            ),
          ),
          const Divider(height: 32),
          Text('خطة الختمة', style: Theme.of(context).textTheme.titleMedium),
          ValueListenableBuilder<bool>(
            valueListenable: settings.khatmaEnabled,
            builder: (context, on, _) => Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: on,
                  title: const Text('خطة ختمة وورد يومي'),
                  subtitle: const Text('يعرض ورد اليوم وشريط تقدم في صفحة المصحف'),
                  onChanged: (v) => settings.setKhatma(enabled: v),
                ),
                if (on) ...[
                  ValueListenableBuilder<int>(
                    valueListenable: settings.khatmaPages,
                    builder: (context, pages, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('الورد اليومي: $pages صفحة — الختمة في ${(khatmaPages / pages).ceil()} يوم',
                            style: Theme.of(context).textTheme.bodySmall),
                        Slider(
                          value: pages.toDouble(),
                          min: 2,
                          max: 60,
                          divisions: 29,
                          label: '$pages',
                          onChanged: (v) => settings.setKhatma(pages: v.round()),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('ابدأ الختمة من النهاردة'),
                      onPressed: () => settings.restartKhatma(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 32),
          Text('المظهر', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          ValueListenableBuilder<String>(
            valueListenable: settings.palette,
            builder: (context, current, _) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: Palettes.all
                  .map((p) => ChoiceChip(
                        label: Text(p.name),
                        selected: current == p.id,
                        onSelected: (_) => settings.setPalette(p.id),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          Text('لون التمييز', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          ValueListenableBuilder<int>(
            valueListenable: settings.accent,
            builder: (context, current, _) => Wrap(
              spacing: 10,
              children: Palettes.accents
                  .map((c) => InkWell(
                        onTap: () => settings.setAccent(c),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(c),
                          child: current == c
                              ? const Icon(Icons.check, size: 18, color: Colors.white)
                              : null,
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: settings.autoNight,
            builder: (context, auto, _) => Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: auto,
                  title: const Text('وضع ليلي تلقائي حسب الوقت'),
                  subtitle: ValueListenableBuilder<int>(
                    valueListenable: settings.nightStart,
                    builder: (context, start, _) => ValueListenableBuilder<int>(
                      valueListenable: settings.nightEnd,
                      builder: (context, end, _) => Text('من ${_hh(start)} إلى ${_hh(end)}'),
                    ),
                  ),
                  onChanged: (v) => settings.setAutoNight(v),
                ),
                if (auto)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final t = await showTimePicker(
                                context: context, initialTime: TimeOfDay(hour: settings.nightStart.value, minute: 0));
                            if (t != null) {
                              await settings.setNightWindow(t.hour, settings.nightEnd.value);
                            }
                          },
                          child: const Text('بداية الليل'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final t = await showTimePicker(
                                context: context, initialTime: TimeOfDay(hour: settings.nightEnd.value, minute: 0));
                            if (t != null) {
                              await settings.setNightWindow(settings.nightStart.value, t.hour);
                            }
                          },
                          child: const Text('نهاية الليل'),
                        ),
                      ),
                    ],
                  ),
              ],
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
            'HElkady-Mushaf v1.2.0\n\n'
            'تطبيق مصحف إلكتروني برواية حفص، يعمل بدون إنترنت، بلا إعلانات وبلا جمع بيانات.\n'
            'التلاوة الصوتية تُبثّ عند الطلب من الإنترنت.',
            style: TextStyle(fontSize: 13, height: 1.8),
          ),
        ],
      ),
    );
  }
}

String _hh(int hour) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return '$h ${hour < 12 ? 'ص' : 'م'}';
}

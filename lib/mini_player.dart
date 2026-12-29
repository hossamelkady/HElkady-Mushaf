import 'package:flutter/material.dart';

import 'audio.dart';
import 'data.dart';
import 'settings.dart';

/// شريط التشغيل الثابت أسفل شاشة القراءة: الآية الحالية، تشغيل/إيقاف،
/// السابق والتالي، شريط تقدّم، والقارئ والسرعة ومؤقّت النوم.
class MiniPlayer extends StatelessWidget {
  final Settings settings;
  const MiniPlayer({super.key, required this.settings});

  static const _sleepChoices = [10, 20, 30, 45, 60];

  void _openPlayerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('القارئ', style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final r in Recitation.reciters)
              ListTile(
                leading: Icon(settings.reciter.value == r.id
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                title: Text(r.name),
                subtitle: Text(r.quality),
                onTap: () async {
                  await settings.setReciter(r.id);
                  await Recitation.setReciter(r.id);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text('طريقة التشغيل', style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final e in Recitation.modes.entries)
              ListTile(
                leading: Icon(settings.audioMode.value == e.key
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                title: Text(e.value),
                subtitle: Text(e.key == 'surah'
                    ? 'يكمل تلقائيًا للآية اللي بعدها لحد آخر السورة'
                    : 'يقف بعد كل آية'),
                onTap: () async {
                  await settings.setAudioMode(e.key);
                  Recitation.mode = e.key;
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text('سرعة التلاوة', style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in Recitation.speeds)
                    ChoiceChip(
                      label: Text(v == 1.0 ? 'عادي' : '${_speedLabel(v)}×'),
                      selected: (settings.audioSpeed.value - v).abs() < 0.01,
                      onSelected: (_) => settings.setAudioSpeed(v),
                    ),
                ],
              ),
            ),
            const Divider(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('مؤقّت النوم', style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in _sleepChoices)
                    ChoiceChip(
                      label: Text('$m دقيقة'),
                      selected: Recitation.sleepLeft.value == m,
                      onSelected: (_) => Recitation.startSleepTimer(m),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.timer_off_outlined, size: 18),
                    label: const Text('إلغاء'),
                    onPressed: Recitation.cancelSleepTimer,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static String _speedLabel(double v) {
    final s = v.toStringAsFixed(2);
    return s.endsWith('0') ? s.substring(0, s.length - 1) : s;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: Recitation.current,
      builder: (context, playing, _) {
        if (playing == null) return const SizedBox.shrink();
        final parts = playing.split(':');
        final surah = QuranData.surah(int.parse(parts[0]));
        final ayah = parts[1];
        return Material(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ValueListenableBuilder<Duration>(
                  valueListenable: Recitation.position,
                  builder: (context, pos, _) {
                    final total = Recitation.duration.value?.inMilliseconds ?? 0;
                    final value = total <= 0 ? 0.0 : (pos.inMilliseconds / total).clamp(0.0, 1.0);
                    return LinearProgressIndicator(value: value, minHeight: 3);
                  },
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.tune),
                      tooltip: 'القارئ والسرعة ومؤقّت النوم',
                      onPressed: () => _openPlayerSheet(context),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous),
                      tooltip: 'الآية السابقة',
                      onPressed: () => Recitation.previous(),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: Recitation.playing,
                      builder: (context, isPlaying, _) => IconButton(
                        iconSize: 34,
                        icon: Icon(isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled),
                        tooltip: isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
                        onPressed: () => isPlaying ? Recitation.pause() : Recitation.resume(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next),
                      tooltip: 'الآية التالية',
                      onPressed: () => Recitation.next(),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openPlayerSheet(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('سورة ${surah.nameAr} — آية $ayah',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            ValueListenableBuilder<String>(
                              valueListenable: settings.reciter,
                              builder: (context, id, _) => Text(
                                Recitation.reciterById(id).name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            ValueListenableBuilder<int?>(
                              valueListenable: Recitation.sleepLeft,
                              builder: (context, left, _) {
                                if (left == null) return const SizedBox.shrink();
                                return Text('مؤقّت النوم: $left دقيقة',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: Theme.of(context).colorScheme.primary));
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    ValueListenableBuilder<double>(
                      valueListenable: settings.audioSpeed,
                      builder: (context, sp, _) => TextButton(
                        onPressed: () => _openPlayerSheet(context),
                        child: Text(sp == 1.0 ? '1×' : '${_speedLabel(sp)}×'),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'إغلاق',
                      onPressed: () => Recitation.stop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

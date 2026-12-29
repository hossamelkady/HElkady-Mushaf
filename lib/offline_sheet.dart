import 'package:flutter/material.dart';

import 'audio.dart';
import 'data.dart';
import 'downloads.dart';

/// Bottom sheet that downloads one surah's recitation for offline listening.
class OfflineSheet extends StatefulWidget {
  final int surahId;
  final String reciterId;
  const OfflineSheet({super.key, required this.surahId, required this.reciterId});

  @override
  State<OfflineSheet> createState() => _OfflineSheetState();
}

class _OfflineSheetState extends State<OfflineSheet> {
  int _done = 0;
  int _total = 1;

  @override
  void initState() {
    super.initState();
    _total = QuranData.ofSurah(widget.surahId).length;
    _load();
  }

  Future<void> _load() async {
    final n = await Downloads.downloadedCount(widget.reciterId, widget.surahId);
    if (mounted) setState(() => _done = n);
  }

  @override
  Widget build(BuildContext context) {
    final key = Downloads.keyOf(widget.reciterId, widget.surahId);
    final reciter = Recitation.reciterById(widget.reciterId);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ValueListenableBuilder<Set<String>>(
          valueListenable: Downloads.active,
          builder: (context, active, _) {
            final running = active.contains(key);
            return ValueListenableBuilder<Map<String, int>>(
              valueListenable: Downloads.progress,
              builder: (context, prog, _) {
                final done = prog[key] ?? _done;
                final complete = done >= _total;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('تحميل السورة للاستماع أوفلاين',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text('${reciter.name} • $_total آية',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                        value: _total == 0 ? 0 : (done / _total).clamp(0.0, 1.0), minHeight: 8),
                    const SizedBox(height: 8),
                    Text(complete ? 'السورة متاحة أوفلاين ✓' : '$done من $_total آية',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 16),
                    if (!complete)
                      FilledButton.icon(
                        icon: const Icon(Icons.download),
                        label: Text(running ? 'بينزل...' : 'نزّل السورة'),
                        onPressed: running
                            ? null
                            : () async {
                                await Downloads.downloadSurah(widget.reciterId, widget.surahId);
                                await _load();
                              },
                      )
                    else
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('امسح التحميل'),
                        onPressed: () async {
                          await Downloads.deleteSurah(widget.reciterId, widget.surahId);
                          await _load();
                          setState(() => _done = 0);
                        },
                      ),
                    const SizedBox(height: 8),
                    Text('الملفات تُحمَّل على الجهاز من ${Recitation.sourceName} وتشتغل بدون إنترنت.',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

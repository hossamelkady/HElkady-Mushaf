import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'data.dart';
import 'settings.dart';

/// Renders one ayah as a picture and hands it to the system share sheet.
Future<void> shareAyahAsImage(BuildContext context, Ayah ayah, Settings settings) async {
  final key = GlobalKey();
  final overlay = Overlay.of(context);
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -4000,
      top: 0,
      child: RepaintBoundary(
        key: key,
        child: AyahShareCard(ayah: ayah, settings: settings),
      ),
    ),
  );
  overlay.insert(entry);
  await Future<void>.delayed(const Duration(milliseconds: 350));
  try {
    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/ayah_${ayah.s}_${ayah.a}.png');
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      text: '${QuranData.surah(ayah.s).nameAr} — آية ${ayah.a} • HElkady-Mushaf',
    );
  } finally {
    entry.remove();
  }
}

/// The picture itself: the ayah in the chosen mushaf font, its reference, and
/// the app name.
class AyahShareCard extends StatelessWidget {
  final Ayah ayah;
  final Settings settings;
  const AyahShareCard({super.key, required this.ayah, required this.settings});

  @override
  Widget build(BuildContext context) {
    final palette = settings.activePalette();
    final surah = QuranData.surah(ayah.s);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: 720,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: palette.background,
          border: Border.all(color: Color(settings.accent.value).withValues(alpha: 0.5), width: 2),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ayah.t,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: settings.fontFamily.value,
                  fontSize: 40,
                  height: 2.0,
                  color: palette.ink,
                )),
            const SizedBox(height: 16),
            Text('سورة ${surah.nameAr} — آية ${ayah.a}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, color: palette.ink.withValues(alpha: 0.75))),
            const SizedBox(height: 6),
            Text('HElkady-Mushaf',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Color(settings.accent.value))),
          ],
        ),
      ),
    );
  }
}

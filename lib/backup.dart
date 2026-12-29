import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'settings.dart';

/// Writes the reader's bookmarks, notes, khatma plan and settings to a JSON
/// file and hands it to the share sheet, so a backup leaves the phone.
Future<void> exportBackup(BuildContext context, Settings settings) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final data = settings.exportBackup();
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    final file = File('${dir.path}/ayat-backup-$stamp.json');
    await file.writeAsString(data, flush: true);
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/json')],
        subject: 'نسخة احتياطية — آيات');
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('تعذّر تصدير النسخة. جرّب تاني.')));
  }
}

/// Reads a backup the reader pastes back in and merges it into the device.
Future<void> importBackup(BuildContext context, Settings settings) async {
  final controller = TextEditingController();
  final text = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('استيراد نسخة'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('الصق نص النسخة الاحتياطية هنا.',
                style: TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(
                hintText: '{ "app": "آيات", ... }',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: const Text('استيراد'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (text == null || text.trim().isEmpty) return;
  final result = await settings.importBackup(text);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
}

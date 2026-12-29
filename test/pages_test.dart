// Renders printed-mushaf pages to PNGs so the line layout can be inspected
// without a device: flutter test --update-goldens test/pages_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf/data.dart';
import 'package:mushaf/mushaf_pages.dart';
import 'package:mushaf/mushaf_pages_view.dart';
import 'package:mushaf/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ByteData> _font(String path) async =>
    ByteData.view((await File(path).readAsBytes()).buffer);

late Settings settings;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final ui = FontLoader('Roboto')
      ..addFont(_font('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'))
      ..addFont(_font('/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf'));
    await ui.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(_font(
          '/tmp/toolchain/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final hafs = FontLoader('KfgqpcHafs')..addFont(rootBundle.load('assets/fonts/kfgqpc_hafs.ttf'));
    await hafs.load();
    SharedPreferences.setMockInitialValues({});
    settings = Settings();
    await settings.load();
    await QuranData.load();
    await MushafPages.load();
  });

  testWidgets('renders printed mushaf pages', (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final page in [2, 23, 604]) {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('ar'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MushafPagesView(key: ValueKey(page), settings: settings, initialPage: page),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(find.byType(MushafPagesView),
          matchesGoldenFile('pages/page_${page.toString().padLeft(3, '0')}.png'));
    }
  });
}

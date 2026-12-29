// Renders the app's screens to PNG goldens so layout and Arabic text can be
// inspected without a device. Run with:
//   flutter test --update-goldens test/screens_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf/audio.dart';
import 'package:mushaf/ayah_sheet.dart';
import 'package:mushaf/content.dart';
import 'package:mushaf/data.dart';
import 'package:mushaf/hadiths_page.dart';
import 'package:mushaf/khatma.dart';
import 'package:mushaf/surah_index_page.dart';
import 'package:mushaf/reading_page.dart';
import 'package:mushaf/settings.dart';
import 'package:mushaf/settings_page.dart';
import 'package:mushaf/sources_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ByteData> _font(String path) async =>
    ByteData.view((await File(path).readAsBytes()).buffer);

/// Arabic UI text needs a real font in the test renderer; DejaVu covers Latin
/// and Noto Naskh Arabic covers Arabic, both registered under Material's
/// default family so nothing in the app has to change.
Future<void> _loadFonts() async {
  final ui = FontLoader('Roboto')
    ..addFont(_font('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'))
    ..addFont(_font('/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf'));
  await ui.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(_font('/tmp/toolchain/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  final hafs = FontLoader('KfgqpcHafs')
    ..addFont(rootBundle.load('assets/fonts/kfgqpc_hafs.ttf'));
  await hafs.load();
  final scheherazade = FontLoader('ScheherazadeNew')
    ..addFont(rootBundle.load('assets/fonts/ScheherazadeNew-Regular.ttf'));
  await scheherazade.load();
  final amiri = FontLoader('AmiriQuran')
    ..addFont(rootBundle.load('assets/fonts/AmiriQuran-Regular.ttf'));
  await amiri.load();
}

Widget _app(Widget home, {double height = 1000}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      theme: ThemeData(
          colorSchemeSeed: const Color(0xFF1B5E20), brightness: Brightness.light, useMaterial3: true),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(420, 1000)),
          child: SizedBox(width: 420, height: height, child: home),
        ),
      ),
    );

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders the app screens', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = Settings();
    // Real file and asset I/O has to run outside the fake-async test zone.
    await tester.runAsync(() async {
      await _loadFonts();
      await QuranData.load();
      await settings.load();
      await Translations.loadIndex();
      await Hadiths.loadMeta();
      // Pre-decode the lazily loaded books so no spinner is animating while
      // the screens are captured.
      await Translations.ofSurah('english_saheeh', 2);
      await Tafsir.ofSurah('muyassar', 2);
      await Hadiths.load();
    });

    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // المصادر والحقوق
    await tester.pumpWidget(_app(const SourcesPage()));
    await _settle(tester);
    await expectLater(find.byType(SourcesPage), matchesGoldenFile('screens/sources_top.png'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await _settle(tester);
    await expectLater(find.byType(SourcesPage), matchesGoldenFile('screens/sources_mid.png'));
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await _settle(tester);
    await expectLater(find.byType(SourcesPage), matchesGoldenFile('screens/sources_end.png'));

    // الإعدادات
    await tester.pumpWidget(_app(SettingsPage(settings: settings)));
    await _settle(tester);
    await expectLater(find.byType(SettingsPage), matchesGoldenFile('screens/settings.png'));

    // sheet الآية مع الترجمة والتفسير
    final ayah = QuranData.ofSurah(2).firstWhere((a) => a.a == 255);
    await tester.pumpWidget(_app(Scaffold(body: AyahSheet(settings: settings, ayah: ayah))));
    await _settle(tester);
    await expectLater(find.byType(AyahSheet), matchesGoldenFile('screens/ayah_sheet.png'));

    // الأحاديث: الأبواب
    await tester.pumpWidget(_app(const HadithsPage()));
    await _settle(tester);
    await expectLater(find.byType(HadithsPage), matchesGoldenFile('screens/hadiths.png'));

    // الأحاديث: باب فرعي
    await tester.pumpWidget(_app(const CategoryPage(categoryId: '4')));
    await _settle(tester);
    await expectLater(find.byType(CategoryPage), matchesGoldenFile('screens/hadith_category.png'));

    // فهرس المصحف مع ورد اليوم
    await settings.setKhatma(enabled: true, pages: 20);
    await settings.setLastRead(2, 142);
    await tester.pumpWidget(_app(SurahIndexPage(settings: settings)));
    await _settle(tester);
    await expectLater(find.byType(SurahIndexPage), matchesGoldenFile('screens/index_wird.png'));

    // صفحة القراءة في الوضع الأفقي على تابلت: صفحتين جنب بعض
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1B5E20), useMaterial3: true),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1200, 900)),
          child: SizedBox(
              width: 1200, height: 900, child: ReadingPage(settings: settings, surahId: 2, initialAyah: 30)),
        ),
      ),
    ));
    await _settle(tester);
    await expectLater(find.byType(ReadingPage), matchesGoldenFile('screens/reading_tablet.png'));
    await tester.binding.setSurfaceSize(null);

    // صفحة حديث
    final hadith = Hadiths.all.firstWhere((h) => h.attribution.isNotEmpty && h.hints.isNotEmpty);
    await tester.pumpWidget(_app(HadithPage(hadith: hadith)));
    await _settle(tester);
    await expectLater(find.byType(HadithPage), matchesGoldenFile('screens/hadith.png'));

    // صفحة القراءة بعد إضافة زر المصادر
    await tester.pumpWidget(_app(ReadingPage(settings: settings, surahId: 1)));
    await _settle(tester);
    await expectLater(find.byType(ReadingPage), matchesGoldenFile('screens/reading.png'));

    // الخطوط الجديدة على صفحة القراءة
    for (final f in ['ScheherazadeNew', 'AmiriQuran']) {
      await settings.setFontFamily(f);
      await tester.pumpWidget(_app(ReadingPage(settings: settings, surahId: 1)));
      await _settle(tester);
      await expectLater(find.byType(ReadingPage), matchesGoldenFile('screens/font_$f.png'));
    }
    await settings.setFontFamily('KfgqpcHafs');

    // شريط التشغيل الثابت أسفل صفحة القراءة
    Recitation.current.value = '2:255';
    Recitation.duration.value = const Duration(seconds: 40);
    Recitation.position.value = const Duration(seconds: 12);
    Recitation.playing.value = true;
    await tester.pumpWidget(_app(ReadingPage(settings: settings, surahId: 2)));
    await _settle(tester);
    await expectLater(find.byType(ReadingPage), matchesGoldenFile('screens/reading_player.png'));
    await tester.pumpWidget(_app(SettingsPage(settings: settings)));
    await _settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await _settle(tester);
    await expectLater(find.byType(SettingsPage), matchesGoldenFile('screens/settings_audio.png'));
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await _settle(tester);
    await expectLater(find.byType(SettingsPage), matchesGoldenFile('screens/settings_theme.png'));
    await Recitation.stop();
    Recitation.current.value = null;
  });
}

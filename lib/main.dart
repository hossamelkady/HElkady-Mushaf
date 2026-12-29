import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'content.dart';
import 'data.dart';
import 'hadiths_page.dart';
import 'settings.dart';
import 'surah_index_page.dart';
import 'search_page.dart';
import 'bookmarks_page.dart';
import 'settings_page.dart';
import 'reading_page.dart';
import 'theme.dart';

void main() {
  runApp(const MushafApp());
}

class MushafApp extends StatefulWidget {
  const MushafApp({super.key});
  @override
  State<MushafApp> createState() => _MushafAppState();
}

class _MushafAppState extends State<MushafApp> {
  final Settings settings = Settings();
  bool _ready = false;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    Future.wait([
      QuranData.load(),
      settings.load(),
      Translations.loadIndex(),
      Hadiths.loadMeta(),
    ]).then((_) {
      if (mounted) setState(() => _ready = true);
    });
    // Automatic night mode follows the clock, so re-check it every minute.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && settings.autoNight.value) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
      );
    }
    final repaint = Listenable.merge([settings.palette, settings.accent, settings.autoNight]);
    return AnimatedBuilder(
      animation: repaint,
      builder: (context, _) {
        final palette = settings.activePalette();
        final theme = Palettes.theme(palette, settings.accent.value);
        return MaterialApp(
          title: 'المصحف',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: theme,
          darkTheme: theme,
          themeMode: ThemeMode.light,
          home: HomePage(settings: settings),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  final Settings settings;
  const HomePage({super.key, required this.settings});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  bool _resumed = false;

  @override
  void initState() {
    super.initState();
    // Opens on the ayah the reader stopped at last time.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_resumed || !mounted) return;
      _resumed = true;
      final last = widget.settings.lastRead;
      if (last == null) return;
      final parts = last.split(':');
      if (parts.length != 2) return;
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ReadingPage(
              settings: widget.settings,
              surahId: int.parse(parts[0]),
              initialAyah: int.parse(parts[1]))));
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      SurahIndexPage(settings: widget.settings),
      const HadithsPage(),
      SearchPage(settings: widget.settings),
      BookmarksPage(settings: widget.settings),
      SettingsPage(settings: widget.settings),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'المصحف'),
          NavigationDestination(icon: Icon(Icons.auto_stories), label: 'الأحاديث'),
          NavigationDestination(icon: Icon(Icons.search), label: 'البحث'),
          NavigationDestination(icon: Icon(Icons.bookmark), label: 'العلامات'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// A colour palette for the mushaf. Sepia, night-green and AMOLED are not
/// Material defaults, so each one carries its own background and ink.
class Palette {
  final String id, name;
  final Brightness brightness;
  final Color background, ink, accentDefault;
  const Palette(this.id, this.name, this.brightness, this.background, this.ink, this.accentDefault);
}

class Palettes {
  static const all = <Palette>[
    Palette('light', 'فاتح', Brightness.light, Color(0xFFFDFCF7), Color(0xFF1B1C18), Color(0xFF1B5E20)),
    Palette('dark', 'داكن', Brightness.dark, Color(0xFF12140F), Color(0xFFE6E6E1), Color(0xFF7CC49A)),
    Palette('sepia', 'سيبيا', Brightness.light, Color(0xFFF4ECD8), Color(0xFF3E2F1C), Color(0xFF8D6E3A)),
    Palette('night', 'أخضر ليلي', Brightness.dark, Color(0xFF0E1F16), Color(0xFFDCE8DD), Color(0xFF7CC49A)),
    Palette('amoled', 'أسود AMOLED', Brightness.dark, Color(0xFF000000), Color(0xFFEDEDED), Color(0xFF8BD4A8)),
  ];

  static Palette byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);

  /// Accent seeds offered in the settings.
  static const accents = <int>[
    0xFF1B5E20, // أخضر
    0xFF8D6E3A, // ذهبي
    0xFF1B4F8A, // أزرق
    0xFF00695C, // تركوازي
    0xFF5B3A8A, // بنفسجي
    0xFF8A2B2B, // عنابي
  ];

  static const accentNames = <int, String>{
    0xFF1B5E20: 'أخضر',
    0xFF8D6E3A: 'ذهبي',
    0xFF1B4F8A: 'أزرق',
    0xFF00695C: 'تركوازي',
    0xFF5B3A8A: 'بنفسجي',
    0xFF8A2B2B: 'عنابي',
  };

  static ThemeData theme(Palette p, int accent) {
    final scheme = ColorScheme.fromSeed(seedColor: Color(accent), brightness: p.brightness).copyWith(
      surface: p.background,
      onSurface: p.ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      appBarTheme: AppBarTheme(backgroundColor: p.background, foregroundColor: p.ink, elevation: 0),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: p.background),
    );
  }
}

/// The mushaf typefaces bundled with the app. All are free to redistribute:
/// KFGQPC Hafs from the King Fahd Complex, Scheherazade New and Amiri Quran
/// under the SIL Open Font License.
class MushafFonts {
  static const all = <String, String>{
    'KfgqpcHafs': 'خط مجمع الملك فهد (حفص)',
    'ScheherazadeNew': 'شهرزاد الجديد',
    'AmiriQuran': 'أميري قرآن',
  };
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf/ayah_of_day.dart';
import 'package:mushaf/data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the daily picks load and every one is a real ayah', () async {
    await QuranData.load();
    await AyahOfDay.load();
    expect(AyahOfDay.picks.length, 366);
    for (final p in AyahOfDay.picks) {
      final ayahs = QuranData.ofSurah(p['s'] as int);
      expect(ayahs.any((a) => a.a == p['a']), isTrue, reason: '${p['s']}:${p['a']}');
      expect((p['t'] as String).isNotEmpty, isTrue);
    }
    final today = ayahOfDay();
    expect(today.t.isNotEmpty, isTrue);
  });
}

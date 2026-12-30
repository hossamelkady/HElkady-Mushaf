# آيات — HElkady-Mushaf

An electronic Mushaf (Hafs narration) for Android, built with Flutter. The King Fahd Complex mushaf text and typeface, with tafsir, search and bookmarks. Works fully offline, no ads.

مصحف إلكتروني برواية حفص للأندرويد، مبني بفلاتر: نص وخط مجمع الملك فهد لطباعة المصحف الشريف، مع تفاسير وبحث وعلامات. يعمل بدون نت وبدون إعلانات.

## Screenshots

<p align="center">
  <img src="screenshots/fatihah.png" alt="Surah Al-Fatihah in the KfgqpcHafs typeface" width="600">
</p>
<p align="center">
  <img src="screenshots/reading.png" alt="A mushaf page from Surah Al-Baqarah" width="600">
</p>

## Features

- The full Quran in the King Fahd Complex Hafs typeface (KfgqpcHafs), laid out by mushaf page
- Surah index with revelation type, ayah count and page number, plus a "continue reading" banner that returns you to where you stopped
- Tafsir per ayah: Al-Muyassar, Ibn Kathir, Al-Jalalayn and Al-Saadi, selectable in settings
- Search across the whole mushaf; every result shows its surah, ayah and page
- Bookmarks: tap any ayah while reading to save it
- Adjustable mushaf font size; light, dark and system themes
- Fully offline: the text, tafsir and font are bundled with the app
- Translations of the meanings in six languages from QuranEnc (English, French, Spanish, German, Turkish, Urdu), each pinned to its own edition version
- Hadith library from HadeethEnc: 3582 hadiths in 493 chapters, Arabic text with grade, attribution (takhrij), explanation and references, searchable and offline
- Per-ayah recitation streamed on demand (nothing bundled) from five reciters — Al-Husary, Al-Minshawi, Abdul Basit, Alafasy, As-Sudais — with a fixed mini player (play/pause, previous/next, progress, reciter picker) and a whole-surah mode
- «Sources and rights» screen: QuranEnc, HadeethEnc, IslamHouse, the KFGQPC text and typeface, tafsir.app and the recitation, with the version of every translation


## بالعربي

- المصحف كامل بخط مجمع الملك فهد (رواية حفص)، ومترتب على صفحات المصحف
- فهرس السور بنوع السورة وعدد آياتها ورقم صفحتها، مع شريط «متابعة القراءة» اللي يرجعك لمكان ما وقفت
- تفسير لكل آية: الميسر، ابن كثير، الجلالين والسعدي، وتختار بينهم من الإعدادات
- بحث في المصحف كله، وكل نتيجة توضح السورة والآية والصفحة
- علامات: اضغط على أي آية أثناء القراءة واحفظها
- التحكم في حجم خط المصحف، ومظهر فاتح أو داكن أو تلقائي
- يعمل بدون نت: النص والتفاسير والخط موجودين جوه التطبيق
- ترجمات معاني القرآن بست لغات من QuranEnc (إنجليزي، فرنسي، إسباني، ألماني، تركي، أردو)، كل ترجمة بإصدارها المثبّت
- مكتبة أحاديث من HadeethEnc: ٣٥٨٢ حديثًا في ٤٩٣ بابًا، بالمتن والدرجة والتخريج والشرح والمراجع، مع بحث وتصفّح، وتعمل أوفلاين
- تلاوة آية بآية من خمسة قرّاء (الحصري، المنشاوي، عبد الباسط، العفاسي، السديس)، تُبثّ عند الطلب (غير مضمّنة في التطبيق)، مع بلاير ثابت فيه تشغيل/إيقاف والسابق والتالي وشريط تقدّم واختيار القارئ، ووضع «السورة كاملة»
- شاشة «المصادر والحقوق»: QuranEnc وHadeethEnc وIslamHouse ونص وخط مجمع الملك فهد وtafsir.app والتلاوة، مع إصدار كل ترجمة


## Run

```bash
flutter pub get
flutter run
```

Golden tests: `flutter test` renders mushaf pages and compares them with the reference images in `test/`.

## Sources and rights

- Quran text and KfgqpcHafs typeface: King Fahd Glorious Quran Printing Complex (qurancomplex.gov.sa)
- Translations of the meanings: QuranEnc.com, used unaltered with the source named, each edition pinned to the version recorded in `assets/data/translations/index.json`
- Hadiths: HadeethEnc.com, Arabic original with grade and attribution, credited in the app
- Tafsirs: tafsir.app
- Recitation: Al-Husary, Al-Minshawi, Abdul Basit, Alafasy and As-Sudais, files from the freely distributed EveryAyah collection, each reciter named on the sources screen
- The app shows all of this on its «المصادر والحقوق» screen; `tool/fetch_content.py` rebuilds the bundled data from the two APIs and pins the versions.

## Data and font

- Quran text and the four tafsir books are bundled as compressed JSON in `assets/data/`
- KfgqpcHafs typeface from the King Fahd Glorious Quran Printing Complex

## Signing and publishing

The release build reads its signing key from `android/key.properties`, which is
never committed. Create your own key once:

```sh
bash tool/make_keystore.sh
```

Then build what the store wants:

```sh
flutter build appbundle --release          # .aab for Google Play
flutter build apk --release --target-platform android-arm64
```

Without `android/key.properties` the build still succeeds but signs with the
debug key, which is only good for testing. R8 shrinking is on for release; the
rules live in `android/app/proguard-rules.pro`.

Privacy policy: [PRIVACY.md](PRIVACY.md).

## Building

The QuranEnc translations and the HadeethEnc library are **not** stored in this
repository: they are fetched at build time so every build carries the latest
published corrections. Run once before building (needs network):

```sh
python3 tool/fetch_content.py
```

It writes `assets/data/translations/*.json.gz` (with a `.notes.json.gz` beside
each one for the footnotes) and `assets/data/hadiths.json.gz`, all ignored by
git. **Update policy:** the script reads the current version of every edition
from the QuranEnc list endpoint and the HadeethEnc archive's `Last-Modified`,
and re-downloads an edition whenever it differs from the version recorded in
`assets/data/translations/index.json`. The app shows each translation's pinned
version on the sources screen, so a rebuild is enough to pick up corrections.

Then:

```sh
flutter pub get
flutter build apk --release --target-platform android-arm64
```

QuranEnc is supervised by جمعية الدعوة بالربوة and جمعية خدمة المحتوى الإسلامي باللغات.

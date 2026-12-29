#!/usr/bin/env python3
"""Rebuild the bundled QuranEnc translations and HadeethEnc hadith library.

Sources
-------
* QuranEnc.com API v1  https://quranenc.com/en/home/api
  Bulk data comes from the per-translation SQLite download
  (https://quranenc.com/downloads/sqlite/<key>.zip). The version of every
  translation is pinned in assets/data/translations/index.json, taken from
  /api/v1/translations/list so the app never mixes versions of one edition.

* HadeethEnc.com bulk download  https://hadeethenc.com/en/browse/download/ar/sqlite
  Arabic original (no translation): title, hadeeth, grade, attribution
  (تخريج), explanation, hints, references and categories.

Both projects allow offline redistribution inside apps as long as the source
is credited; the app credits them on the «المصادر والحقوق» screen.

Usage:  python3 tool/fetch_content.py
"""

import gzip
import json
import os
import re
import sqlite3
import sys
import time
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "assets", "data")
CACHE = os.path.join(ROOT, "tool", ".cache")

# Translations bundled with the app. Add a key here and re-run to include
# another QuranEnc edition; the version comes from the API, never hardcoded.
TRANSLATIONS = [
    "english_saheeh",
    "french_rashid",
    "spanish_garcia",
    "german_bubenheim",
    "turkish_rwwad",
    "urdu_junagarhi",
]

QURANENC_LIST = "https://quranenc.com/api/v1/translations/list?localization=ar"
QURANENC_SQLITE = "https://quranenc.com/downloads/sqlite/{key}.zip"
HADEETHENC_SQLITE = "https://hadeethenc.com/en/browse/download/ar/sqlite"

FOOTNOTE_MARK = re.compile(r"\[\d+\]")


def fetch(url, dest):
    if os.path.exists(dest) and os.path.getsize(dest) > 0:
        return dest
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": "HElkady-Mushaf/build"})
    with urllib.request.urlopen(req, timeout=120) as r, open(dest, "wb") as f:
        f.write(r.read())
    return dest


def write_gz(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    raw = json.dumps(obj, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with gzip.GzipFile(path, "wb", compresslevel=9, mtime=0) as f:
        f.write(raw)
    return len(raw), os.path.getsize(path)


def build_translations():
    list_path = fetch(QURANENC_LIST, os.path.join(CACHE, "quranenc_list_ar.json"))
    with open(list_path, encoding="utf-8") as f:
        lst = json.load(f)
    by_key = {t["key"]: t for t in lst["translations"]}
    index = []
    for key in TRANSLATIONS:
        meta = by_key.get(key)
        if meta is None:
            sys.exit(f"QuranEnc no longer lists translation '{key}'")
        zip_path = fetch(QURANENC_SQLITE.format(key=key), os.path.join(CACHE, key + ".zip"))
        db_path = os.path.join(CACHE, key + ".sqlite")
        if not os.path.exists(db_path):
            with zipfile.ZipFile(zip_path) as z:
                z.extractall(CACHE)
            if not os.path.exists(db_path):
                sys.exit(f"unexpected archive layout for {key}")
        con = sqlite3.connect(db_path)
        out = {}
        for sura, aya, text in con.execute(
                "select sura, aya, translation from translations order by sura, aya"):
            text = FOOTNOTE_MARK.sub("", text or "").strip()
            out.setdefault(str(sura), {})[str(aya)] = text
        con.close()
        raw, gz = write_gz(os.path.join(DATA, "translations", key + ".json.gz"), out)
        index.append({
            "key": key,
            "title": meta["title"],
            "description": meta.get("description") or "",
            "language_iso_code": meta["language_iso_code"],
            "direction": meta["direction"],
            "version": meta["version"],
            "last_update": meta["last_update"],
            "ayat": sum(len(v) for v in out.values()),
            "url": f"https://quranenc.com/ar/browse/{key}",
        })
        print(f"  {key}: {sum(len(v) for v in out.values())} ayat, {raw//1024} KB -> {gz//1024} KB gz, v{meta['version']}")

    doc = {
        "source": "QuranEnc.com",
        "source_url": "https://quranenc.com/en/home/api",
        "source_note": "ترجمات معاني القرآن الكريم من موقع QuranEnc — مجمع الملك فهد لطباعة المصحف الشريف",
        "generated": time.strftime("%Y-%m-%d"),
        "translations": index,
    }
    with open(os.path.join(DATA, "translations", "index.json"), "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
    print(f"  index: {len(index)} translations")


def build_hadiths():
    zip_path = fetch(HADEETHENC_SQLITE, os.path.join(CACHE, "hadeethenc_ar.zip"))
    db_path = os.path.join(CACHE, "hadeethenc_ar.sqlite")
    if not os.path.exists(db_path):
        with zipfile.ZipFile(zip_path) as z:
            name = [n for n in z.namelist() if n.endswith(".sqlite")][0]
            with z.open(name) as src, open(db_path, "wb") as dst:
                dst.write(src.read())
    con = sqlite3.connect(db_path)
    cats = []
    for cid, title, num, parent in con.execute(
            "select id, title, num, parent_id from categories order by id"):
        cats.append({"id": str(cid), "title": title, "count": num,
                     "parent": None if not parent else str(parent)})
    links = {}
    for cid, hid in con.execute("select category_id, hadeeth_id from category_hadeeth"):
        links.setdefault(str(hid), []).append(str(cid))
    cols = [c[1] for c in con.execute("pragma table_info(hadeeths)")]
    hadiths = []
    for row in con.execute("select * from hadeeths order by id"):
        h = dict(zip(cols, row))
        hadiths.append({
            "id": str(h["id"]),
            "title": h.get("title") or "",
            "text": h.get("hadeeth") or "",
            "grade": h.get("grade") or "",
            "attribution": h.get("attribution") or "",
            "explanation": h.get("explanation") or "",
            "hints": [x for x in (h.get("hints") or "").split("\n") if x.strip()],
            "reference": h.get("reference") or "",
            "cats": sorted(links.get(str(h["id"]), [])),
        })
    con.close()
    doc = {
        "source": "HadeethEnc.com",
        "source_url": "https://hadeethenc.com/en/api-docs",
        "source_note": "الموسوعة الحديثية المترجمة — hadeethenc.com",
        "generated": time.strftime("%Y-%m-%d"),
        "count": len(hadiths),
        "categories": cats,
        "hadiths": hadiths,
    }
    raw, gz = write_gz(os.path.join(DATA, "hadiths.json.gz"), doc)
    with open(os.path.join(DATA, "hadiths_meta.json"), "w", encoding="utf-8") as f:
        json.dump({"source": doc["source"], "generated": doc["generated"],
                   "count": len(hadiths), "categories": len(cats)}, f, ensure_ascii=False, indent=1)
    print(f"  hadiths: {len(hadiths)} in {len(cats)} categories, {raw//1024} KB -> {gz//1024} KB gz")


if __name__ == "__main__":
    print("QuranEnc translations")
    build_translations()
    print("HadeethEnc hadiths")
    build_hadiths()

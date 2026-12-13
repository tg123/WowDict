#!/usr/bin/env python3
"""Build the WoW name dictionary (WowDict_Data/wow_*.lua) from official game data.

Every creature, item, spell, zone and faction has the same ID in the enUS and
zhCN client data, so pairing the two name columns gives the official Chinese
name for each English name. Single words are then learned from the names they
appear in: "Nightsaber" occurs in "Young Nightsaber" (幼年夜刃豹), "Elder
Nightsaber" (年长的夜刃豹), ... and the Chinese text those names share, 夜刃豹,
is the word's translation. Words that are not common English (per ECDICT
frequency/tags) are flagged as WoW coinages.

Data comes from https://wago.tools (DB2 CSV exports of the game client) for
every product (Retail, WoW Forever, Classic flavors), merged into one list.

Usage:
    python tools/build_wow.py --ecdict path/to/ecdict.csv
Downloads are cached in tools/.cache/wago/.
"""

import argparse
import csv
import json
import math
import os
import re
import sys
import time
import urllib.request
from collections import Counter, defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_dict  # noqa: E402
import pack  # noqa: E402

ROOT = build_dict.ROOT
CACHE = os.path.join(ROOT, "tools", ".cache", "wago")
UA = {"User-Agent": "WowDict-build (https://github.com/tg123)"}

# Earlier products win ties (WoW Forever first: its names are the classic ones).
PRODUCTS = ["wowf", "wow_classic_era", "wow_anniversary", "wow_classic", "wow_classic_titan", "wow"]

# table -> (name column, kind)
TABLES = {
    "creature": ("Name_lang", "n"),
    "itemsparse": ("Display_lang", "i"),
    "spellname": ("Name_lang", "s"),
    "areatable": ("AreaName_lang", "z"),
    "faction": ("Name_lang", "f"),
}
KIND_RANK = {"z": 0, "f": 1, "n": 2, "i": 3, "s": 4}

JUNK_RE = re.compile(
    r"\b(?:DNT|DND|OLD|UNUSED|Unused|unused|TEST|Test|test|QA|Deprecated|DEPRECATED|PH|NYI|zz|ZZ|Monster)\b"
    r"|[\[\]<>{}()_|\\/=+#@$%^&*~]|^zz|^\d+$")
CJK_RE = re.compile(r"[\u3400-\u9fff\uac00-\ud7af]")
CJK_TARGETS = ("zhCN", "zhTW", "koKR")
LATIN_RE = re.compile(r"[A-Za-z]")
TOKEN_RE = re.compile(r"[A-Za-z0-9'\u2019\-]+")

MAX_NAME_WORDS = 10
MIN_WORD_NAMES = 2
MIN_COVERAGE = 0.5


def fetch(url, path):
    if os.path.exists(path) and os.path.getsize(path) > 0:
        return path
    os.makedirs(os.path.dirname(path), exist_ok=True)
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=300) as r, open(path + ".tmp", "wb") as f:
                while True:
                    chunk = r.read(1 << 20)
                    if not chunk:
                        break
                    f.write(chunk)
            os.replace(path + ".tmp", path)
            return path
        except Exception as e:  # noqa: BLE001 - retry any network error
            print("  retry %s: %s" % (url, e), file=sys.stderr)
            time.sleep(5 * (attempt + 1))
    raise RuntimeError("download failed: " + url)


def latest_builds():
    path = os.path.join(CACHE, "builds.json")
    fetch("https://wago.tools/api/builds", path)
    with open(path, encoding="utf-8") as f:
        builds = json.load(f)
    out = {}
    for product in PRODUCTS:
        entries = builds.get(product) or []
        if entries:
            out[product] = entries[0]["version"]
    return out


def read_names(product, build, table, locale):
    col, _ = TABLES[table]
    path = os.path.join(CACHE, product, build, "%s.%s.csv" % (table, locale))
    url = "https://wago.tools/db2/%s/csv?build=%s&locale=%s" % (table, build, locale)
    try:
        fetch(url, path)
    except RuntimeError as e:
        print("  skip:", e, file=sys.stderr)
        return {}
    names = {}
    with open(path, encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames or col not in reader.fieldnames:
            return {}
        for row in reader:
            v = (row.get(col) or "").strip()
            if v:
                names[row["ID"]] = v
    return names


# Mirror of Lemma.Normalize in WowDict/Lemma.lua.
def normalize(word):
    word = word.replace("\u2019", "'").replace("\u2018", "'").replace("`", "'").lower()
    word = re.sub(r"[\x80-\U0010ffff]", "", word)
    word = re.sub(r"^[^a-z]+", "", word)
    word = re.sub(r"[^a-z.]+$", "", word)
    if not re.search(r"[a-z]\.[a-z]", word):
        word = re.sub(r"\.+$", "", word)
    return word or None


def name_key(name):
    """Key as built by Dict.LookupPhrase/LookupAt: normalized words joined by spaces."""
    words = []
    for tok in TOKEN_RE.findall(name):
        w = normalize(tok)
        if not w:
            return None
        words.append(w)
    return " ".join(words) if words else None


def clean_zh(zh):
    zh = zh.strip().replace("\t", " ").replace("\n", " ").replace("\r", "")
    return zh


def collect(builds, source, target):
    votes = defaultdict(Counter)  # key -> Counter((zh, kind))
    first_seen = {}
    for pi, (product, build) in enumerate(builds.items()):
        for table, (_, kind) in TABLES.items():
            print("%s %s %s" % (product, build, table), file=sys.stderr)
            en = read_names(product, build, table, source)
            zh = read_names(product, build, table, target)
            n = 0
            for id_, en_name in en.items():
                zh_name = zh.get(id_)
                if not zh_name or zh_name == en_name or (target in CJK_TARGETS and not CJK_RE.search(zh_name)):
                    continue
                if JUNK_RE.search(en_name) or len(en_name) > 60:
                    continue
                if len(en_name.split()) > MAX_NAME_WORDS or LATIN_RE.search(zh_name) and len(zh_name) > 30:
                    continue
                key = name_key(en_name)
                if not key:
                    continue
                zh_name = clean_zh(zh_name)
                votes[key][(zh_name, kind)] += 1
                first_seen.setdefault((key, zh_name), (pi, KIND_RANK[kind]))
                n += 1
            print("  pairs: %d" % n, file=sys.stderr)
    names = {}
    for key, c in votes.items():
        best = max(c.items(), key=lambda kv: (kv[1], -first_seen[(key, kv[0][0])][0],
                                              -first_seen[(key, kv[0][0])][1]))
        names[key] = best[0]
    return names


def cjk_substrings(s, lo=2, hi=6):
    s = re.sub(r"[^\u3400-\u9fff]", " ", s)
    out = set()
    for part in s.split():
        for n in range(lo, min(hi, len(part)) + 1):
            for i in range(len(part) - n + 1):
                out.add(part[i:i + n])
    return out


def learn_words(names):
    """token -> zh, learned from the names containing the token."""
    by_token = defaultdict(list)
    for key, (zh, _) in names.items():
        for tok in set(key.split()):
            if len(tok) >= 3:
                by_token[tok].append(zh)
    total = len(names)
    df = Counter()
    for zh, _ in names.values():
        df.update(cjk_substrings(zh))
    learned = {}
    for tok, zhs in by_token.items():
        if len(zhs) < MIN_WORD_NAMES:
            continue
        sample = zhs[:400]
        cov = Counter()
        for zh in sample:
            cov.update(cjk_substrings(zh))
        best, best_score = None, 0.0
        for sub, c in cov.items():
            coverage = c / len(sample)
            if coverage < MIN_COVERAGE:
                continue
            # Prefer substrings specific to this token, then longer ones.
            score = coverage * math.log(total / df[sub]) * (1 + 0.1 * len(sub))
            if score > best_score:
                best, best_score = sub, score
        if best and best_score > 1.0:
            learned[tok] = best
    return learned


def write(names, learned, english, out_dir, meta, extra_files):
    entries = {}
    for key, (zh, kind) in names.items():
        coined = english is not None and " " not in key and key not in english
        entries[key] = [zh, kind, "w" if coined else "", ""]
    for tok, zh in learned.items():
        coined = english is not None and tok not in english
        if tok in entries:
            # Keep the official name; add the learned word meaning if different.
            if entries[tok][0] != zh:
                entries[tok][3] = zh
        else:
            entries[tok] = [zh, "w", "w" if coined else "", ""]

    lines = {key: "\t".join(v).rstrip("\t") for key, v in entries.items()}
    size = pack.write_pack(out_dir, lines, meta, "tools/build_wow.py from game data (wago.tools)",
                           extra_files=extra_files)
    print("names: %d, learned words: %d, entries: %d, bytes: %d"
          % (len(names), len(learned), len(entries), size), file=sys.stderr)


def english_words(ecdict_csv):
    """Common English single words (ECDICT CORE class)."""
    words = set()
    with open(ecdict_csv, encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            if build_dict.classify_row(row) == build_dict.CORE and " " not in row["word"].strip():
                words.add(row["word"].strip().lower())
    return words


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--source", default="enUS", help="game locale of the text being read")
    ap.add_argument("--target", default="zhCN", help="locale of the translations")
    ap.add_argument("--ecdict", help="ecdict.csv, used to flag WoW coinages (enUS source only)")
    ap.add_argument("--out", help="pack folder (default WowDict_WoW_<source>_<target>)")
    args = ap.parse_args()
    out = args.out or os.path.join(ROOT, "WowDict_WoW_%s_%s" % (args.source, args.target))

    english = None
    if args.source == "enUS":
        ecdict = args.ecdict or os.path.join(ROOT, "tools", ".cache", "ecdict.csv")
        if not os.path.exists(ecdict):
            build_dict.download(ecdict)
        english = english_words(ecdict)

    builds = latest_builds()
    print("builds:", builds, file=sys.stderr)
    names = collect(builds, args.source, args.target)
    # Word learning compares shared CJK substrings, so it needs a CJK target.
    learned = learn_words(names) if args.target in CJK_TARGETS else {}
    # Hand-written terms live next to the generated files and are kept as-is.
    extra = [n for n in ("Glossary.lua",) if os.path.exists(os.path.join(out, n))]
    write(names, learned, english, out, {
        "title": "WowDict WoW names %s-%s" % (args.source, args.target),
        "notes": "Official WoW name translations for WowDict (from game data). Loaded on demand.",
        "kind": "names", "source": args.source, "target": args.target, "priority": 10,
    }, extra)


if __name__ == "__main__":
    main()

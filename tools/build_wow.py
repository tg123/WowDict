#!/usr/bin/env python3
"""Build WoW name packs for every client language from official game data.

Every creature, item, spell, zone and faction has the same ID in every
locale's client data (wago.tools DB2 exports of all products: Retail, WoW
Forever and the Classic flavors). Instead of one pack per language pair, each
language gets two packs and any pair loads two of them:

  WowDict_WoW_<loc>       (X-WowDict-Pack: wow-index, Source: <loc>, Target: *)
      key \t ids \t flag \t learned zhCN \t learned zhTW \t learned koKR
      key   = name as typed in game, normalised (tools/textnorm.py)
      ids   = comma list like n2671,i25 (kind letter + ID), best first (at most 2)
      flag  = w when an English single word is not common English (WoW coinage)
      learned = translation of a single word learned from the names it
                appears in (CJK targets only): "Nightsaber" -> 夜刃豹
  WowDict_WoWNames_<loc>  (X-WowDict-Pack: wow-names, Source: *, Target: <loc>)
      id \t name

Usage:
    python tools/build_wow.py [--ecdict ecdict.csv] [--locales enUS,zhCN,...]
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
import textnorm  # noqa: E402

ROOT = build_dict.ROOT
CACHE = os.path.join(ROOT, "tools", ".cache", "wago")
UA = {"User-Agent": "WowDict-build (https://github.com/tg123)"}

LOCALES = ["enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW"]
LEARN_TARGETS = ["zhCN", "zhTW", "koKR"]  # word learning compares shared substrings

# Earlier products win when an ID's name differs between them.
PRODUCTS = ["wowf", "wow_classic_era", "wow_anniversary", "wow_classic", "wow_classic_titan", "wow"]

# table -> (name column, kind letter)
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
MAX_NAME_WORDS = 10
MAX_IDS = 2
MIN_WORD_NAMES = 2
MIN_COVERAGE = 0.5


def fetch(url, path):
    if os.path.exists(path) and os.path.getsize(path) > 0:
        return path
    os.makedirs(os.path.dirname(path), exist_ok=True)
    for attempt in range(5):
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
    return {p: builds[p][0]["version"] for p in PRODUCTS if builds.get(p)}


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
            v = (row.get(col) or "").strip().replace("\t", " ").replace("\r", " ").replace("\n", " ")
            if v:
                names[row["ID"]] = v
    return names


def collect(builds, locales):
    """Returns names[locale][id] and rank[id] (lower = preferred)."""
    names = {loc: {} for loc in locales}
    rank = {}
    for pi, (product, build) in enumerate(builds.items()):
        for table, (_, kind) in TABLES.items():
            en = read_names(product, build, table, "enUS")
            valid = {i for i, n in en.items()
                     if not JUNK_RE.search(n) and len(n) <= 60 and len(n.split()) <= MAX_NAME_WORDS}
            for loc in locales:
                got = en if loc == "enUS" else read_names(product, build, table, loc)
                added = 0
                for id_, name in got.items():
                    if id_ not in valid:
                        continue
                    key = kind + id_
                    if key not in names[loc]:
                        names[loc][key] = name
                        added += 1
                print("%s %s %s %s: +%d" % (product, build, table, loc, added), file=sys.stderr)
            for id_ in valid:
                rank.setdefault(kind + id_, (pi, KIND_RANK[kind], int(id_)))
    return names, rank


def cjk_substrings(s, lo=2, hi=6):
    s = re.sub(r"[^\u3400-\u9fff\uac00-\ud7af]", " ", s)
    out = set()
    for part in s.split():
        for n in range(lo, min(hi, len(part)) + 1):
            for i in range(len(part) - n + 1):
                out.add(part[i:i + n])
    return out


def learn_words(source_names, target_names, locale):
    """token -> learned translation, from the target names of the IDs whose
    source name contains the token."""
    by_token = defaultdict(list)
    target_all = []
    for id_, name in source_names.items():
        tgt = target_names.get(id_)
        if not tgt or tgt == name:
            continue
        target_all.append(tgt)
        key = textnorm.name_key(name, locale)
        if not key:
            continue
        for tok in set(key.split()):
            if len(tok) >= 3 and not textnorm.is_cjk(tok[0]):
                by_token[tok].append(tgt)
    total = max(1, len(target_all))
    df = Counter()
    for tgt in set(target_all):
        df.update(cjk_substrings(tgt))
    learned = {}
    for tok, tgts in by_token.items():
        tgts = sorted(set(tgts))
        if len(tgts) < MIN_WORD_NAMES:
            continue
        sample = tgts[:400]
        cov = Counter()
        for t in sample:
            cov.update(cjk_substrings(t))
        best, best_score = None, 0.0
        for sub, c in cov.items():
            coverage = c / len(sample)
            if coverage < MIN_COVERAGE:
                continue
            score = coverage * math.log(total / max(1, df[sub])) * (1 + 0.1 * len(sub))
            if score > best_score:
                best, best_score = sub, score
        if best and best_score > 1.0:
            learned[tok] = best
    return learned


def english_words(ecdict_csv):
    words = set()
    with open(ecdict_csv, encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            if build_dict.classify_row(row) == build_dict.CORE and " " not in row["word"].strip():
                words.add(row["word"].strip().lower())
    return words


def is_english(word, english):
    """True if word or a regular inflection of it is a real English word (dragons, wolves, fished)."""
    if word in english:
        return True
    w = word[:-2] if word.endswith("'s") else word
    stems = [w]
    if w.endswith("ies"):
        stems.append(w[:-3] + "y")
    if w.endswith("ves"):
        stems += [w[:-3] + "f", w[:-3] + "fe"]
    if w.endswith("es"):
        stems.append(w[:-2])
    if w.endswith("s") and not w.endswith("ss"):
        stems.append(w[:-1])
    for suffix in ("ed", "ing", "er", "est"):
        if w.endswith(suffix) and len(w) > len(suffix) + 2:
            base = w[:-len(suffix)]
            stems += [base, base + "e"]
            if len(base) > 2 and base[-1] == base[-2]:
                stems.append(base[:-1])
            if base.endswith("i"):
                stems.append(base[:-1] + "y")
    return any(s in english for s in stems)


def write_index(loc, names, rank, learned, english, out_dir, referenced):
    ids_by_key = defaultdict(list)
    for id_, name in names[loc].items():
        key = textnorm.name_key(name, loc)
        if key:
            ids_by_key[key].append(id_)
    lines = {}
    for key, ids in ids_by_key.items():
        ids = sorted(set(ids), key=lambda i: rank.get(i, (99, 9, 0)))[:MAX_IDS]
        referenced.update(ids)
        coined = english is not None and " " not in key and not is_english(key, english)
        cols = [",".join(ids), "w" if coined else ""]
        cols += [learned.get(t, {}).get(key, "") for t in LEARN_TARGETS]
        lines[key] = "\t".join(cols).rstrip("\t")
    # Learned words that are not names themselves (e.g. "nightsaber" only in "young nightsaber").
    for t in LEARN_TARGETS:
        for tok in learned.get(t, {}):
            if tok not in lines:
                coined = english is not None and not is_english(tok, english)
                cols = ["", "w" if coined else ""] + [learned.get(x, {}).get(tok, "") for x in LEARN_TARGETS]
                lines[tok] = "\t".join(cols).rstrip("\t")
    size = pack.write_pack(out_dir, lines, {
        "title": "WowDict WoW names (%s text)" % loc,
        "notes": "Index of official WoW names in %s for WowDict (game data). Loaded on demand." % loc,
        "kind": "wow-index", "source": loc, "target": "*", "priority": 10,
        "credit": "World of Warcraft game data", "license": "Blizzard Entertainment",
    }, "tools/build_wow.py from game data (wago.tools)")
    print("index %s: %d keys, %d bytes" % (loc, len(lines), size), file=sys.stderr)


def write_names(loc, names, out_dir, referenced):
    # Only IDs some language's index points to: retail has many IDs per name.
    lines = {id_: name for id_, name in names[loc].items() if id_ in referenced}
    size = pack.write_pack(out_dir, lines, {
        "title": "WowDict WoW names (%s translations)" % loc,
        "notes": "Official WoW names in %s for WowDict (game data). Loaded on demand." % loc,
        "kind": "wow-names", "source": "*", "target": loc, "priority": 10,
        "credit": "World of Warcraft game data", "license": "Blizzard Entertainment",
    }, "tools/build_wow.py from game data (wago.tools)")
    print("names %s: %d ids, %d bytes" % (loc, len(lines), size), file=sys.stderr)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--locales", default=",".join(LOCALES))
    ap.add_argument("--ecdict", help="ecdict.csv, to flag WoW coinages in English names")
    ap.add_argument("--out", default=ROOT, help="directory receiving the pack folders")
    args = ap.parse_args()
    locales = args.locales.split(",")

    ecdict = args.ecdict or os.path.join(ROOT, "tools", ".cache", "ecdict.csv")
    if "enUS" in locales and not os.path.exists(ecdict):
        build_dict.download(ecdict)
    english = english_words(ecdict) if "enUS" in locales else None

    builds = latest_builds()
    print("builds:", builds, file=sys.stderr)
    names, rank = collect(builds, locales)

    referenced = set()
    for loc in locales:
        learned = {}
        for t in LEARN_TARGETS:
            if t != loc and t in names:
                learned[t] = learn_words(names[loc], names[t], loc)
        write_index(loc, names, rank, learned, english if loc == "enUS" else None,
                    os.path.join(args.out, "WowDict_WoW_" + loc), referenced)
    for loc in locales:
        write_names(loc, names, os.path.join(args.out, "WowDict_WoWNames_" + loc), referenced)


if __name__ == "__main__":
    main()

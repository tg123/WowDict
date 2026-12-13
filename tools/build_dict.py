#!/usr/bin/env python3
"""Build the WowDict_Data addon from ECDICT (https://github.com/skywind3000/ECDICT, MIT).

Usage:
    python tools/build_dict.py [--csv path/to/ecdict.csv] [--out WowDict_Data]

Without --csv the script downloads ecdict.csv into tools/.cache/.

Output: one Lua file per first letter. Each file registers two-letter buckets:

    local B = WowDict.AddBucket
    B("ab", [==[abandon\t...\n...]==])

Every bucket is a single string of lines, sorted by key:

    key \t phonetic \t definition line 1 \t definition line 2 ...
    key \t @lemma                       (irregular inflection redirect)

Keys are lowercase. The in-game lookup is a plain string.find for "\nkey\t",
so the dictionary costs roughly its text size in memory and no table entries.
"""

import argparse
import csv
import os
import re
import sys
import urllib.request
from collections import defaultdict

ECDICT_URL = "https://raw.githubusercontent.com/skywind3000/ECDICT/master/ecdict.csv"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

WORD_RE = re.compile(r"^[A-Za-z][A-Za-z'\- .]*[A-Za-z.]$|^[A-Za-z]$")
MAX_DEF_LINES = 4
MAX_LINE_CHARS = 64
MAX_PHRASE_WORDS = 4


def candidates(w):
    """Mirror of Lemma.Candidates in WowDict/Lemma.lua (set semantics only)."""
    out = {w}

    def add(x):
        if x and len(x) >= 2:
            out.add(x)

    def undouble(x):
        if len(x) >= 3 and x[-1] == x[-2] and x[-1] not in "aeiou":
            add(x[:-1])

    def ends(x, suffix):
        return len(x) > len(suffix) and x.endswith(suffix)

    s = w
    if ends(s, "'s"):
        s = s[:-2]
        add(s)
    elif ends(s, "'"):
        s = s[:-1]
        add(s)

    if ends(s, "ies") and len(s) > 4:
        add(s[:-3] + "y")
    if ends(s, "ves"):
        add(s[:-3] + "f")
        add(s[:-3] + "fe")
    if ends(s, "es"):
        add(s[:-2])
    if ends(s, "s") and not ends(s, "ss"):
        add(s[:-1])
    if ends(s, "ied"):
        add(s[:-3] + "y")
    if ends(s, "ed"):
        add(s[:-2])
        add(s[:-1])
        undouble(s[:-2])
    if ends(s, "ing"):
        stem = s[:-3]
        add(stem)
        add(stem + "e")
        undouble(stem)
        if ends(stem, "y"):
            add(stem[:-1] + "ie")
    if ends(s, "ier"):
        add(s[:-3] + "y")
    if ends(s, "iest"):
        add(s[:-4] + "y")
    if ends(s, "er"):
        add(s[:-2])
        add(s[:-1])
        undouble(s[:-2])
    if ends(s, "est"):
        add(s[:-3])
        add(s[:-2])
        undouble(s[:-3])
    if ends(s, "ily"):
        add(s[:-3] + "y")
    if ends(s, "ly"):
        add(s[:-2])
    if ends(s, "men"):
        add(s[:-3] + "man")
    return out


def to_int(v):
    try:
        return int(v)
    except (TypeError, ValueError):
        return 0


TECH_RE = re.compile(r"^\s*(?:[a-z]+\.\s*)?\[(?:医|化|生|动|植|地|矿|药|解|微|生化|电|计|物|数|天|昆|鱼|鸟|细菌|病毒|遗|核|冶|机|建|军|法|经|纺|农|林|气|海|摄|印|电子|无|自|心|人名|地名)\]")
MAX_RARE_WORD_LEN = 16
COMMON_RANK = 8000  # words of untagged phrases must be within this frq/bnc rank

CORE, EXTRA, PHRASE = 1, 2, 3


def classify_row(row):
    """Return CORE (common word), EXTRA (rarer single word), PHRASE (candidate phrase) or None."""
    word = row["word"].strip()
    if not WORD_RE.match(word) or len(word) > 40:
        return None
    if "  " in word or ".." in word:
        return None
    translation = row["translation"].strip()
    if not translation:
        return None
    collins = to_int(row["collins"])
    oxford = to_int(row["oxford"])
    tag = row["tag"].strip()
    bnc = to_int(row["bnc"])
    frq = to_int(row["frq"])
    nwords = len(word.split())
    if nwords > MAX_PHRASE_WORDS:
        return None
    if nwords > 1:
        if collins or oxford or tag:
            return CORE
        if "." in word or "-" in word or TECH_RE.match(translation):
            return None
        return PHRASE
    if "." in word:
        # Abbreviations: keep only well-known ones.
        return CORE if (collins or oxford or tag or (frq and frq < 30000)) else None
    if collins or oxford or tag or bnc or frq:
        return CORE
    if (word.islower() and row["phonetic"].strip() and len(word) <= MAX_RARE_WORD_LEN
            and not TECH_RE.match(translation)):
        return EXTRA
    return None


def score(row):
    collins = to_int(row["collins"])
    oxford = to_int(row["oxford"])
    frq = to_int(row["frq"]) or 10 ** 7
    bnc = to_int(row["bnc"]) or 10 ** 7
    return (collins + oxford * 3, -min(frq, bnc))


def clean_line(line):
    line = line.strip().replace("\t", " ").replace("\r", "")
    # Private-use code points in ECDICT are lost glyphs from old sources.
    line = re.sub("[\ue000-\uf8ff]", "", line)
    line = re.sub(r"\s+", " ", line)
    if len(line) > MAX_LINE_CHARS:
        cut = line.rfind("；", 0, MAX_LINE_CHARS)
        if cut < MAX_LINE_CHARS // 3:
            cut = line.rfind(",", 0, MAX_LINE_CHARS)
        if cut < MAX_LINE_CHARS // 3:
            cut = MAX_LINE_CHARS
        line = line[:cut].rstrip("；, ")
    return line


def clean_defs(translation):
    lines = [clean_line(x) for x in translation.replace("\\n", "\n").split("\n")]
    lines = [x for x in lines if x]
    normal = [x for x in lines if not x.startswith("[网络]")]
    web = [x for x in lines if x.startswith("[网络]")]
    out = normal[:MAX_DEF_LINES]
    if len(out) < MAX_DEF_LINES and web:
        out.append(web[0])
    return out


def clean_phonetic(p):
    p = re.sub("[\ue000-\uf8ff]", "", p.strip().replace("\t", " "))
    return p if len(p) <= 40 else ""


def parse_exchange(ex):
    forms = []
    for part in ex.split("/"):
        if ":" not in part:
            continue
        kind, val = part.split(":", 1)
        if kind in ("p", "d", "i", "3", "s", "r", "t") and val:
            forms.append(val.strip())
    return forms


def bucket_key(key):
    return key[:2] if len(key) >= 2 else key + " "


def long_bracket(text):
    level = 1
    while ("]" + "=" * level + "]") in text:
        level += 1
    return "=" * level


def download(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    print("downloading", ECDICT_URL, file=sys.stderr)
    urllib.request.urlretrieve(ECDICT_URL, path)


def build(csv_path, out_dir):
    entries = {}  # key -> (rank, word, phonetic, defs, exchange)
    phrases = []
    common_words = set()
    total = 0

    def put(row):
        word = row["word"].strip()
        defs = clean_defs(row["translation"])
        if not defs:
            return
        key = word.lower()
        # Prefer the lowercase headword ("polish" over "Polish"), then the more common one.
        rank = (word == key, score(row))
        old = entries.get(key)
        if old and old[0] >= rank:
            return
        entries[key] = (rank, word, clean_phonetic(row["phonetic"]), defs, row["exchange"])

    with open(csv_path, encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            total += 1
            kind = classify_row(row)
            if kind == PHRASE:
                phrases.append(row)
            elif kind:
                put(row)
                rank = min(to_int(row["frq"]) or 10 ** 7, to_int(row["bnc"]) or 10 ** 7)
                if kind == CORE and rank <= COMMON_RANK:
                    common_words.add(row["word"].strip().lower())

    # Untagged phrases are kept only when every word is a common word, which
    # keeps idioms ("look forward to") and drops jargon ("bronchi segmentalis superior").
    before = len(entries)
    for row in phrases:
        parts = row["word"].strip().lower().replace("'", " ").split()
        if (len(parts) <= 3 and all(p in common_words for p in parts)
                and "[" not in row["translation"] and len(row["translation"]) <= 120):
            put(row)
    print("phrases added: %d" % (len(entries) - before), file=sys.stderr)

    redirects = {}
    for key, (_, _, _, _, exchange) in entries.items():
        if " " in key:
            continue
        for form in parse_exchange(exchange):
            f = form.lower()
            if f in entries or f in redirects or not WORD_RE.match(f):
                continue
            if key in candidates(f):
                continue
            redirects[f] = key

    buckets = defaultdict(list)
    for key, (_, _, phon, defs, _) in entries.items():
        buckets[bucket_key(key)].append(key + "\t" + phon + "\t" + "\t".join(defs))
    for form, lemma in redirects.items():
        buckets[bucket_key(form)].append(form + "\t@" + lemma)

    by_letter = defaultdict(list)
    for bk in buckets:
        by_letter[bk[0]].append(bk)

    os.makedirs(out_dir, exist_ok=True)
    for old in os.listdir(out_dir):
        if re.fullmatch(r"[a-z]\.lua", old):
            os.remove(os.path.join(out_dir, old))

    files = []
    size = 0
    for letter in sorted(by_letter):
        name = letter + ".lua"
        parts = ["-- Generated by tools/build_dict.py from ECDICT (MIT). Do not edit.\n",
                 "local B = WowDict.AddBucket\n"]
        for bk in sorted(by_letter[letter]):
            lines = sorted(buckets[bk])
            body = "\n".join(lines) + "\n"
            eq = long_bracket(body)
            parts.append('B("%s", [%s[\n%s]%s])\n' % (bk, eq, body, eq))
        data = "".join(parts)
        with open(os.path.join(out_dir, name), "w", encoding="utf-8", newline="\n") as f:
            f.write(data)
        size += len(data.encode("utf-8"))
        files.append(name)

    toc = os.path.join(out_dir, "WowDict_Data.toc")
    with open(toc, "w", encoding="utf-8", newline="\n") as f:
        f.write(TOC_HEADER)
        for name in files:
            f.write(name + "\n")

    print("rows read: %d, entries: %d, redirects: %d, files: %d, bytes: %d"
          % (total, len(entries), len(redirects), len(files), size), file=sys.stderr)


TOC_HEADER = """## Interface: 120200, 120107, 16001, 50504, 40402, 38002, 30405, 20506, 11509
## Title: WowDict Data
## Notes: English-Chinese dictionary for WowDict (ECDICT, MIT). Loaded on demand.
## Author: Boshi Lian
## Version: @project-version@
## Dependencies: WowDict
## LoadOnDemand: 1

"""


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--csv", help="path to ecdict.csv (downloaded when omitted)")
    ap.add_argument("--out", default=os.path.join(ROOT, "WowDict_Data"))
    args = ap.parse_args()
    csv_path = args.csv or os.path.join(ROOT, "tools", ".cache", "ecdict.csv")
    if not os.path.exists(csv_path):
        download(csv_path)
    build(csv_path, args.out)


if __name__ == "__main__":
    main()

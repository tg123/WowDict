#!/usr/bin/env python3
# /// script
# dependencies = ["wordfreq[cjk]==3.1.1"]
# ///
"""Build the WowDict_ECDICT_enUS_zhCN dictionary pack from ECDICT
(https://github.com/skywind3000/ECDICT, MIT), with wordfreq commonness levels
(CC BY-SA 4.0).

Usage:
    uv run tools/build_dict.py [--csv path/to/ecdict.csv] [--out WowDict_enUS_zhCN]

Without --csv the script downloads ecdict.csv into tools/.cache/.
See tools/pack.py for the pack format. Lines:

    key \t level \t phonetic \t definition line 1 \t definition line 2 ...
    (level: 1 = most common .. 10 = rarest)
    key \t @lemma                       (irregular inflection redirect)

Keys are lowercase.
"""

import argparse
import csv
import os
import re
import sys
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pack  # noqa: E402
from difficulty import word_level as frequency_level  # noqa: E402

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


def word_level(row):
    return frequency_level(row["word"].strip().lower(), "enUS")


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


# Part of ECDICT's phonetics comes from an old dictionary with its own font.
# Glyphs that font drew differently were imported as the wrong characters:
# "\\\\:" is the long schwa, "^" is g, "?" is several lost vowels and "j" is
# both the real /j/ and the short u ("'snәjplaj" = snowplow, "'pjә(r)" = poor).
VOWELS = "aeiouyæɑɔɒʌәəɛεєɜɪʊɚɝ"
PHONETIC_FIXES = [(re.compile(rx), to) for rx, to in (
    (r"^dj:\s*", ""),  # "DJ:" label (Daniel Jones notation)
    ("\ue143", "ɪ"),
    ("[\ue000-\uf8ff]", ""),
    (r"\\+\s*:\s*", "ә:"),
    (r"\^", "g"),
    (r"\(\?@\)", "(US)"),
    (r"ә\?", "әu"),
    (r"\?ә", "єә"),
    (r"f\?l", "ful"),
    (r"\(璻\)", "(r)"),
    ("й:", "ә:"),
    (r"[\[\]/=]", ""),  # the UI adds its own brackets
)]
# Phonetics containing one of these come from other sources, where j is only /j/.
INTACT_U_RE = re.compile(r"[ʊɒɪɜˈ]|[әə]u")
SHORT_U_FIXES = [(re.compile(rx), to) for rx, to in (
    (r"(?<=[әa])j(?=j)", "u"),
    (r"(?<=j)j", "u"),
    # The real /j/ needs a vowel after it. Exceptions: an optional "(j)", a
    # stress mark inside the syllable ("d'ju:" as "dj'u:") and a final French /j/.
    (r"(?<![:'(])j(?![j" + VOWELS + r"]|'(?:[uʊ]|ɑ:d))", "u"),
    (r"(?<=')j(?![j" + VOWELS + "-])", "u"),
    # Second half of the diphthongs әu and au; "-yard", "-year" and "-jack" keep their j.
    (r"(?<=ә)j(?=[" + VOWELS + r"])(?![uʊ]|ɑ:d|ә:|æk$)", "u"),
    (r"(?<=[aɑ])j(?=[әia])", "u"),
    (r"(?<=[bn])j(?=i$)|(?<=l)j(?=ai$)", "u"),  # shibui, luluai
    (r"(?<=f)ji$", "ul"),  # fingerful
    # uә in a stressed syllable: poor, plural, sure.
    (r"(^|[',])((?!l?j)[^\W" + VOWELS + r"jnv]*)j(?=ә(?![:uj]))", r"\1\2u"),
    (r"(?<=[',]l)j(?=ә\(?r)", "u"),
)]
# uә in an unstressed syllable, told from /jә/ by spelling: casual, not Georgia.
WEAK_UA_RE = re.compile(r"(?<=[ʃʒr])j(?=ә)")
WEAK_UA_SPELLING_RE = re.compile(r"[dtsxr]u[aor]")


def clean_phonetic(p, word=""):
    p = p.strip().replace("\t", " ")
    intact = INTACT_U_RE.search(p)
    for rx, to in PHONETIC_FIXES:
        p = rx.sub(to, p)
    if not intact:
        for rx, to in SHORT_U_FIXES:
            p = rx.sub(to, p)
        if WEAK_UA_SPELLING_RE.search(word.lower()):
            p = WEAK_UA_RE.sub("u", p)
    p = p.strip()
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


def long_bracket(text):
    return pack.long_bracket(text)


def download(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    print("downloading", ECDICT_URL, file=sys.stderr)
    urllib.request.urlretrieve(ECDICT_URL, path)


def build(csv_path, out_dir, reverse_dir=None):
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
        entries[key] = (rank, word, clean_phonetic(row["phonetic"], word), defs, row["exchange"], word_level(row))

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

    # Inflected forms ("grew", "went") often have no frequency of their own and
    # only a "grow的过去式" note: give them their base word's level and meanings.
    form_note = re.compile(r"的(过去式|过去分词|现在分词|复数|比较级|最高级)|第三人称单数")
    for key, (rank, word, phon, defs, exchange, level) in list(entries.items()):
        base = next((p[2:].strip().lower() for p in exchange.split("/") if p.startswith("0:")), None)
        if not base or base == key or base not in entries:
            continue
        b = entries[base]
        if all(form_note.search(d) and len(d) <= 24 for d in defs):
            defs = defs + b[3][:MAX_DEF_LINES - 1]
        entries[key] = (rank, word, phon, defs, exchange, min(level, b[5]))

    redirects = {}
    for key, (_, _, _, _, exchange, _) in entries.items():
        if " " in key:
            continue
        for form in parse_exchange(exchange):
            f = form.lower()
            if f in entries or f in redirects or not WORD_RE.match(f):
                continue
            if key in candidates(f):
                continue
            redirects[f] = key

    # Line: key \t level \t phonetic \t definitions...
    lines = {}
    for key, (_, _, phon, defs, _, level) in entries.items():
        lines[key] = "%d\t%s\t%s" % (level, phon, "\t".join(defs))
    for form, lemma in redirects.items():
        lines[form] = "@" + lemma

    size = pack.write_pack(out_dir, lines, {
        "title": "WowDict English-Chinese",
        "notes": "English-Chinese dictionary for WowDict (ECDICT, MIT). Loaded on demand.",
        "kind": "general", "source": "enUS", "target": "zhCN", "priority": 20, "levels": 10,
        "credit": "ECDICT + wordfreq", "license": "MIT; CC BY-SA 4.0 (frequency levels)",
    }, "tools/build_dict.py from ECDICT (MIT) + wordfreq (CC BY-SA 4.0)")

    print("rows read: %d, entries: %d, redirects: %d, bytes: %d"
          % (total, len(entries), len(redirects), size), file=sys.stderr)

    if reverse_dir:
        def is_form(key, exchange):
            base = next((p[2:].strip().lower() for p in exchange.split("/") if p.startswith("0:")), None)
            return bool(base and base != key and base in entries)
        write_reverse({k: (v[3], v[5], is_form(k, v[4])) for k, v in entries.items()}, reverse_dir)


# Chinese -> English: every Chinese term in a definition points back to its
# headword. Terms are what remains after removing part-of-speech labels,
# [domain] tags and parentheses, split at separators.
TERM_SPLIT_RE = re.compile(r"[,，;；、/|]")
POS_RE = re.compile(r"^(?:[a-z]+\.\s*(?:&\s*[a-z]+\.\s*)?)+")
TERM_RE = re.compile(r"^[\u4e00-\u9fff]{1,8}$")
MAX_REVERSE_WORDS = 8
MAX_REVERSE_LEVEL = 9  # skip the rarest words: they swamp common terms


def reverse_terms(defs):
    """Yields (term, line_index, term_index) for a word's definition lines."""
    for li, line in enumerate(defs):
        if line.startswith("[网络]"):
            continue
        line = POS_RE.sub("", line)
        line = re.sub(r"\[[^\]]*\]|（[^）]*）|\([^)]*\)|<[^>]*>", "", line)
        for ti, term in enumerate(TERM_SPLIT_RE.split(line)):
            term = term.strip()
            if TERM_RE.match(term):
                yield term, li, ti


def write_reverse(words, out_dir):
    """words: key -> (defs, level, is_inflected_form). Writes the zhCN -> enUS reverse pack."""
    index = {}
    for key, (defs, level, form) in words.items():
        if level > MAX_REVERSE_LEVEL or "." in key or form:
            continue
        for term, li, ti in reverse_terms(defs):
            # Single words before phrases, then common before rare, then primary meanings.
            score = (" " in key, level, li, ti, len(key))
            best = index.setdefault(term, {})
            if key not in best or score < best[key]:
                best[key] = score
    lines = {}
    for term, cands in index.items():
        ranked = sorted(cands, key=lambda k: cands[k])[:MAX_REVERSE_WORDS]
        lines[term] = "\t".join(ranked)
    size = pack.write_pack(out_dir, lines, {
        "title": "WowDict Chinese-English (reverse)",
        "notes": "Chinese to English reverse lookup for the WowDict dictionary window (ECDICT, MIT).",
        "kind": "reverse", "source": "enUS", "target": "zhCN", "priority": 30,
        "credit": "ECDICT + wordfreq", "license": "MIT; CC BY-SA 4.0 (frequency ranking)",
    }, "tools/build_dict.py from ECDICT (MIT) + wordfreq (CC BY-SA 4.0)")
    print("reverse terms: %d, bytes: %d" % (len(lines), size), file=sys.stderr)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--csv", help="path to ecdict.csv (downloaded when omitted)")
    ap.add_argument("--out", default=os.path.join(ROOT, "WowDict_ECDICT_enUS_zhCN"))
    ap.add_argument("--reverse-out", default=os.path.join(ROOT, "WowDict_ECDICT_Reverse_enUS_zhCN"),
                    help="Chinese -> English reverse pack ('' to skip)")
    args = ap.parse_args()
    csv_path = args.csv or os.path.join(ROOT, "tools", ".cache", "ecdict.csv")
    if not os.path.exists(csv_path):
        download(csv_path)
    build(csv_path, args.out, args.reverse_out)


if __name__ == "__main__":
    main()

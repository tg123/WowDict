#!/usr/bin/env python3
# /// script
# dependencies = ["wordfreq[cjk]==3.1.1"]
# ///
"""Build general dictionary packs from open dictionaries (all CC BY-SA):

  CC-CEDICT  (mdbg.net)        Chinese -> English:  WowDict_CEDICT_zhCN_enUS, WowDict_CEDICT_zhTW_enUS
  HanDeDict  (zydeo/HanDeDict) Chinese -> German:   WowDict_HanDeDict_zhCN_deDE, ..._zhTW_deDE
                               German -> Chinese:   WowDict_HanDeDict_deDE_zhCN, ..._deDE_zhTW
  Wiktionary (kaikki.org)      X -> English:        WowDict_Wiktionary_<loc>_enUS
                               English -> X:        WowDict_Wiktionary_enUS_<loc> (translation tables)
                               Japanese is a translation target only, not a WoW client language.

Lines follow the general pack format (tools/pack.py):
  key \t level \t phonetic \t definition ...   or   key \t @lemma (inflected form)

Usage: uv run tools/build_general.py [--only cedict,handedict,wiktionary] [--langs deDE,frFR]
Downloads are cached in tools/.cache/general/.
"""

import argparse
import gzip
import json
import os
import re
import sys
import urllib.request
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pack  # noqa: E402
import textnorm  # noqa: E402
from difficulty import word_level  # noqa: E402

ROOT = textnorm.ROOT
CACHE = os.path.join(ROOT, "tools", ".cache", "general")
CC = "CC BY-SA 4.0"

CEDICT_URL = "https://www.mdbg.net/chinese/export/cedict/cedict_1_0_ts_utf-8_mdbg.txt.gz"
HANDEDICT_URL = "https://raw.githubusercontent.com/zydeo/HanDeDict/master/handedict.u8"
KAIKKI_URL = "https://kaikki.org/dictionary/{0}/kaikki.org-dictionary-{1}.jsonl.gz"
# Client locale(s) -> Wiktionary language name.
WIKTIONARY = {
    "deDE": "German", "frFR": "French", "esES,esMX": "Spanish", "itIT": "Italian",
    "ptBR": "Portuguese", "ruRU": "Russian", "koKR": "Korean",
}

MAX_DEFS = 4
MAX_DEF_CHARS = 90
CEDICT_RE = re.compile(r"^(\S+) (\S+) \[([^\]]*)\] /(.*)/\s*$")


def fetch(url, name):
    path = os.path.join(CACHE, name)
    if not os.path.exists(path):
        os.makedirs(CACHE, exist_ok=True)
        print("downloading", url, file=sys.stderr)
        req = urllib.request.Request(url, headers={"User-Agent": "WowDict-build"})
        with urllib.request.urlopen(req, timeout=600) as r, open(path + ".tmp", "wb") as f:
            while True:
                chunk = r.read(1 << 20)
                if not chunk:
                    break
                f.write(chunk)
        os.replace(path + ".tmp", path)
    return path


def clean(text):
    text = re.sub(r"\s+", " ", text.replace("\t", " ")).strip()
    return text if len(text) <= MAX_DEF_CHARS else text[:MAX_DEF_CHARS - 1].rstrip() + "…"


def clean_pinyin(pinyin):
    """CC-CEDICT writes ü as "u:" and an unknown reading as "xx5"."""
    pinyin = pinyin.replace("u:", "ü").replace("U:", "Ü")
    return "" if "xx5" in pinyin.split() else pinyin


def clean_ipa(ipa):
    """Drops the delimiters. "/a/ ~ /b/" keeps both variants, "/a/ [b]" only the first."""
    ipa = re.sub(r"[/\]]\s*~\s*[/\[]", " ~ ", ipa.strip().strip("/[]"))
    return re.sub(r"[/\[\]]", "", re.split(r"[/\]]\s*\[", ipa)[0]).strip()


def read_cedict_format(path, opener=open):
    """Yields (traditional, simplified, pinyin, [definitions])."""
    with opener(path, "rt", encoding="utf-8") as f:
        for line in f:
            if line.startswith("#"):
                continue
            m = CEDICT_RE.match(line.strip())
            if m:
                trad, simp, pinyin, defs = m.groups()
                yield trad, simp, clean_pinyin(pinyin), [d for d in defs.split("/") if d.strip()]


def chinese_packs(entries, target, credit, folder):
    """entries: list of (trad, simp, pinyin, defs). Writes zhCN and zhTW packs."""
    for locale, idx in (("zhCN", 1), ("zhTW", 0)):
        merged = {}
        for e in entries:
            key = textnorm.normalize_generic(e[idx])
            if not key:
                continue
            phon, defs = merged.setdefault(key, (e[2], []))
            for d in e[3]:
                d = clean(d)
                if d and d not in defs and len(defs) < MAX_DEFS * 2:
                    defs.append(d)
        lines = {k: "%d\t%s\t%s" % (word_level(k, locale), phon, "\t".join(defs[:MAX_DEFS * 2]))
                 for k, (phon, defs) in merged.items()}
        out = os.path.join(ROOT, "WowDict_%s_%s_%s" % (folder, locale, target))
        size = pack.write_pack(out, lines, {
            "title": "WowDict %s %s-%s" % (credit, locale, target),
            "notes": "%s dictionary (%s -> %s) for WowDict. Loaded on demand." % (credit, locale, target),
            "kind": "general", "source": locale, "target": target, "priority": 20,
            "credit": credit + " + wordfreq", "license": CC, "levels": 10,
        }, "tools/build_general.py from %s (%s)" % (credit, CC))
        print("%s %s->%s: %d entries, %d bytes" % (credit, locale, target, len(lines), size), file=sys.stderr)


def build_cedict():
    path = fetch(CEDICT_URL, "cedict.txt.gz")
    chinese_packs(list(read_cedict_format(path, gzip.open)), "enUS", "CC-CEDICT", "CEDICT")


GERMAN_TERM_RE = re.compile(r"^[^\d()<>\[\]{}=+*/\\]{2,40}$")


def build_handedict():
    path = fetch(HANDEDICT_URL, "handedict.u8")
    entries = list(read_cedict_format(path))
    chinese_packs(entries, "deDE", "HanDeDict", "HanDeDict")
    # German -> Chinese: each German term in a definition points back to the
    # headword. Ranked: the whole definition is the term (熊 = "Bär") first,
    # then shorter (more basic) Chinese words.
    for locale, idx in (("zhCN", 1), ("zhTW", 0)):
        index = defaultdict(dict)
        for e in entries:
            head = "%s [%s]" % (e[idx], e[2])
            for d in e[3]:
                d = re.sub(r"\([^)]*\)|\[[^\]]*\]|<[^>]*>", "", d).strip()
                terms = [t.strip() for t in re.split(r"[;,]", d)]
                for term in terms:
                    if not GERMAN_TERM_RE.match(term) or len(term.split()) > 4:
                        continue
                    key = textnorm.name_key(term, "deDE")
                    if not key:
                        continue
                    score = (term != d, len(terms), len(e[idx]))
                    if head not in index[key] or score < index[key][head]:
                        index[key][head] = score
        lines = {k: "%d\t\t%s" % (word_level(k, "deDE"), "\t".join(sorted(v, key=v.get)[:MAX_DEFS * 2]))
                 for k, v in index.items()}
        out = os.path.join(ROOT, "WowDict_HanDeDict_deDE_%s" % locale)
        size = pack.write_pack(out, lines, {
            "title": "WowDict HanDeDict deDE-%s" % locale,
            "notes": "German -> Chinese from HanDeDict for WowDict. Loaded on demand.",
            "kind": "general", "source": "deDE", "target": locale, "priority": 20,
            "credit": "HanDeDict + wordfreq", "license": CC, "levels": 10,
        }, "tools/build_general.py from HanDeDict (%s)" % CC)
        print("HanDeDict deDE->%s: %d entries, %d bytes" % (locale, len(lines), size), file=sys.stderr)


POS = {"noun": "n.", "verb": "v.", "adj": "adj.", "adv": "adv.", "name": "name", "pron": "pron.",
       "prep": "prep.", "conj": "conj.", "num": "num.", "intj": "int.", "phrase": "phr."}


# English Wiktionary translation tables: English -> these languages.
# (English -> Simplified Chinese comes from ECDICT.)
EN_TRANSLATIONS = {
    "de": "deDE", "fr": "frFR", "es": "esES,esMX", "it": "itIT", "pt": "ptBR", "ru": "ruRU",
    "ko": "koKR", "ja": "jaJP",
}
MAX_WORDS_PER_SENSE = 5


def translation_targets(t):
    """Target locales (each possibly a comma list) for a kaikki translation item."""
    code = t.get("code") or t.get("lang_code") or ""
    if code in EN_TRANSLATIONS:
        return [EN_TRANSLATIONS[code]]
    if code in ("zh", "cmn"):
        tags = " ".join(t.get("tags") or [])
        if "Traditional" in tags:
            return ["zhTW"]
        if "Simplified" in tags:
            return ["zhCN"]
        return ["zhCN", "zhTW"]  # same form in both scripts
    return []


def pack_meta(source, target, pivot):
    via = " (via English translation tables)" if pivot else " (translation tables)"
    return {
        "title": "WowDict Wiktionary %s-%s" % (source.split(",")[0], target.split(",")[0]),
        "notes": "%s -> %s from Wiktionary%s (kaikki.org) for WowDict." % (source, target, via),
        "kind": "general", "source": source, "target": target, "priority": 30 if pivot else 25,
        "credit": "Wiktionary (kaikki.org) + wordfreq", "license": CC, "levels": 10,
    }


# Pairs that have a direct dictionary are not pivoted.
DIRECT_PAIRS = {("deDE", "zhCN"), ("deDE", "zhTW"), ("zhCN", "deDE"), ("zhTW", "deDE"),
                ("zhCN", "zhTW"), ("zhTW", "zhCN")}
# Russian translations carry stress marks (драко́н) that game text never has.
STRESS_RE = re.compile("[\u0300\u0301]")


def source_word(word, locale):
    """A translation word as it appears in game text, for keys and levels."""
    return STRESS_RE.sub("", word) if locale == "ruRU" else word


def build_wiktionary_en():
    """English -> each language from the translation tables, plus every other
    pair linked through the same English sense (German Wolf <-> French loup)."""
    path = fetch(KAIKKI_URL.format("English", "English"), "kaikki-English.jsonl.gz")
    out = defaultdict(dict)    # target locale -> english key -> [ipa, [lines]]
    pivot = defaultdict(dict)  # (source, target) -> key -> [lines]
    # English keys drop non-ASCII ("café" -> "caf"), so the level is taken from
    # the source spellings; spellings sharing a key take the easiest level.
    key_levels = {}
    with gzip.open(path, "rt", encoding="utf-8") as f:
        for raw in f:
            try:
                item = json.loads(raw)
            except ValueError:
                continue
            word = item.get("word") or ""
            if len(word) > 40 or len(word.split()) > 4:
                continue
            key = textnorm.name_key(word, "enUS")
            if not key:
                continue
            trans = list(item.get("translations") or [])
            for s in item.get("senses") or []:
                trans += s.get("translations") or []
            if not trans:
                continue
            pos = POS.get(item.get("pos"), "")
            ipa = next((p.get("ipa") for p in item.get("sounds") or [] if p.get("ipa")), "")
            senses = defaultdict(lambda: defaultdict(list))  # sense -> locale -> words
            for t in trans:
                w = (t.get("word") or "").strip()
                if not w or len(w) > 40:
                    continue
                sense = clean(t.get("sense") or "")
                for loc in translation_targets(t):
                    if w not in senses[sense][loc] and len(senses[sense][loc]) < MAX_WORDS_PER_SENSE:
                        senses[sense][loc].append(w)
            for sense, by_loc in senses.items():
                label = (pos + " " + sense).strip()
                for loc, words in by_loc.items():
                    if loc == "zhCN":
                        continue  # English -> Simplified Chinese comes from ECDICT
                    _, lines = out[loc].setdefault(key, [ipa, []])
                    key_levels[key] = min(key_levels.get(key, 10), word_level(word, "enUS"))
                    line = clean((label + ": " if label else "") + ", ".join(words))
                    if len(lines) < MAX_DEFS and line not in lines:
                        lines.append(line)
                # Pivot: every word in language A -> the words of language B in this sense.
                gloss = word + (" (" + sense + ")" if sense else "")
                for a, a_words in by_loc.items():
                    a_main = a.split(",")[0]
                    if a_main == "jaJP":
                        continue  # No Japanese game text; Japanese-to-source search uses the forward pack.
                    for b, b_words in by_loc.items():
                        if a == b or (a_main, b.split(",")[0]) in DIRECT_PAIRS:
                            continue
                        line = clean(gloss + ": " + ", ".join(b_words))
                        for aw in a_words:
                            ak = textnorm.name_key(source_word(aw, a_main), a_main)
                            if not ak:
                                continue
                            lines = pivot[(a, b)].setdefault(ak, [])
                            if len(lines) < MAX_DEFS and line not in lines:
                                lines.append(line)
    for loc, entries in out.items():
        lines = {}
        for k, (ipa, defs) in entries.items():
            lines[k] = "%d\t%s\t%s" % (key_levels[k], clean_ipa(ipa), "\t".join(defs))
        meta = pack_meta("enUS", loc, False)
        size = pack.write_pack(os.path.join(ROOT, "WowDict_Wiktionary_enUS_%s" % loc.split(",")[0]), lines, meta,
                               "tools/build_general.py from Wiktionary via kaikki.org (%s)" % CC)
        print("Wiktionary enUS->%s: %d entries, %d bytes" % (loc, len(lines), size), file=sys.stderr)
    for (a, b), entries in sorted(pivot.items()):
        lines = {k: "%d\t\t%s" % (word_level(k, a), "\t".join(v)) for k, v in entries.items()}
        dest = os.path.join(ROOT, "WowDict_Wiktionary_%s_%s" % (a.split(",")[0], b.split(",")[0]))
        size = pack.write_pack(dest, lines, pack_meta(a, b, True),
                               "tools/build_general.py from Wiktionary via kaikki.org (%s)" % CC)
        print("Wiktionary pivot %s->%s: %d entries, %d bytes" % (a, b, len(lines), size), file=sys.stderr)


def build_wiktionary(locales):
    for locs, language in WIKTIONARY.items():
        main = locs.split(",")[0]
        if locales and main not in locales:
            continue
        path = fetch(KAIKKI_URL.format(language, language), "kaikki-%s.jsonl.gz" % language)
        entries, redirects = {}, {}
        with gzip.open(path, "rt", encoding="utf-8") as f:
            for raw in f:
                try:
                    item = json.loads(raw)
                except ValueError:
                    continue
                word = item.get("word") or ""
                if len(word) > 40 or len(word.split()) > 4:
                    continue
                key = textnorm.name_key(word, main)
                if not key:
                    continue
                senses = item.get("senses") or []
                glosses, lemma = [], None
                for s in senses:
                    if s.get("form_of") and not lemma:
                        lemma = (s["form_of"][0] or {}).get("word")
                    for g in s.get("glosses") or []:
                        g = clean(g)
                        if g and g not in glosses:
                            glosses.append(g)
                if not glosses:
                    continue
                if lemma and all(s.get("form_of") for s in senses):
                    lk = textnorm.name_key(lemma, main)
                    if lk and lk != key:
                        redirects.setdefault(key, lk)
                    continue
                pos = POS.get(item.get("pos"), "")
                ipa = next((p.get("ipa") for p in item.get("sounds") or [] if p.get("ipa")), "")
                phon, defs = entries.setdefault(key, [ipa, []])
                for g in glosses[:MAX_DEFS]:
                    line = (pos + " " + g).strip()
                    if len(defs) < MAX_DEFS and line not in defs:
                        defs.append(line)
        lines = {k: "%d\t%s\t%s" % (word_level(k, main), clean_ipa(phon), "\t".join(defs))
                 for k, (phon, defs) in entries.items()}
        for k, lk in redirects.items():
            if k not in lines and lk in lines:
                lines[k] = "@" + lk
        out = os.path.join(ROOT, "WowDict_Wiktionary_%s_enUS" % main)
        size = pack.write_pack(out, lines, {
            "title": "WowDict Wiktionary %s-enUS" % main,
            "notes": "%s -> English from Wiktionary (kaikki.org) for WowDict. Loaded on demand." % language,
            "kind": "general", "source": locs, "target": "enUS", "priority": 20,
            "credit": "Wiktionary (kaikki.org) + wordfreq", "license": CC, "levels": 10,
        }, "tools/build_general.py from Wiktionary via kaikki.org (%s)" % CC)
        print("Wiktionary %s->enUS: %d entries, %d bytes" % (locs, len(lines), size), file=sys.stderr)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--only", default="cedict,handedict,wiktionary,wiktionary-en")
    ap.add_argument("--langs", default="", help="Wiktionary languages (default: all)")
    args = ap.parse_args()
    only = set(args.only.split(","))
    if "cedict" in only:
        build_cedict()
    if "handedict" in only:
        build_handedict()
    if "wiktionary" in only:
        build_wiktionary(set(filter(None, args.langs.split(","))))
    if "wiktionary-en" in only:
        build_wiktionary_en()


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Print the language coverage matrix of the built packs (markdown).

Each cell lists the general dictionaries for source (row) -> target (column):
  E = ECDICT, C = CC-CEDICT, H = HanDeDict, W = Wiktionary, w = Wiktionary
  linked through English translation tables, plus "WoW" when the WoW name
  packs cover the pair. Usage: python tools/coverage.py
"""

import glob
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLIENT_LOCALES = ["enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW"]
TARGET_LOCALES = CLIENT_LOCALES + ["jaJP"]
LETTER = {"ECDICT": "E", "CC-CEDICT": "C", "HanDeDict": "H", "Wiktionary (kaikki.org)": "W"}


def packs():
    for toc in glob.glob(os.path.join(ROOT, "WowDict_*", "WowDict_*.toc")):
        meta = {}
        with open(toc, encoding="utf-8") as f:
            for line in f:
                m = re.match(r"^## ([\w-]+):\s*(.*?)\s*$", line)
                if m:
                    meta[m.group(1)] = m.group(2)
        if "X-WowDict-Pack" in meta:
            yield meta


def matches(declared, wanted):
    return declared == "*" or wanted in (declared or "").split(",")


def main():
    all_packs = list(packs())
    print("| source \\ target | " + " | ".join(TARGET_LOCALES) + " |")
    print("|---|" + "---|" * len(TARGET_LOCALES))
    for s in CLIENT_LOCALES:
        row = []
        for t in TARGET_LOCALES:
            if s == t:
                row.append("—")
                continue
            letters = set()
            index = names = False
            for p in all_packs:
                kind = p["X-WowDict-Pack"]
                if not (matches(p.get("X-WowDict-Source"), s) and matches(p.get("X-WowDict-Target"), t)):
                    continue
                if kind == "general":
                    credit = re.sub(r" \+ wordfreq$", "", p.get("X-WowDict-Credit", ""))
                    letter = LETTER.get(credit, "?")
                    if letter == "W" and "via English" in p.get("Notes", ""):
                        letter = "w"
                    letters.add(letter)
                index = index or kind == "wow-index"
                names = names or kind == "wow-names"
            cell = "".join(sorted(letters))
            if index and names:
                cell = (cell + " " if cell else "") + "WoW"
            row.append(cell or "")
        print("| **%s** | %s |" % (s, " | ".join(row)))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Build WowDict/Fonts/WowDict.ttf: a subset of Noto Sans SC (SIL OFL 1.1)
containing only the characters WowDict can display.

English WoW clients have no Chinese glyphs in their default fonts, so the
popup and reader use this bundled font.

Usage:
    uv run --with fonttools tools/build_font.py --font NotoSansSC.ttf --latin NotoSans.ttf --extra NotoSansJP.ttf

Run after building the dictionaries (the character set comes from all packs).
Noto Sans SC has no IPA symbols, so those glyphs are copied from Noto Sans.
Optional donor fonts cover missing glyphs, including Japanese with Noto Sans JP.
Sources (SIL OFL 1.1):
    https://github.com/google/fonts/tree/main/ofl/notosanssc
    https://github.com/google/fonts/tree/main/ofl/notosans
    https://github.com/google/fonts/tree/main/ofl/notosansjp
"""

import argparse
import glob
import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "WowDict", "Fonts", "WowDict.ttf")


def used_characters():
    chars = set(chr(c) for c in range(0x20, 0x7F))
    # Every pack plus the addon's own strings.
    paths = glob.glob(os.path.join(ROOT, "WowDict_*", "*.lua"))
    paths += glob.glob(os.path.join(ROOT, "WowDict", "*.lua"))
    for path in paths:
        with open(path, encoding="utf-8") as f:
            chars.update(f.read())
    # Basic Multilingual Plane only: the format 4 cmap cannot map beyond U+FFFF,
    # and supplementary characters (rare CJK extensions, emoji) are negligible.
    return {c for c in chars if 0x20 <= ord(c) <= 0xFFFF}


def add_glyphs(font, donor, chars):
    """Copy (decomposed) glyphs for chars from donor into font. Both must be
    TrueType-outline fonts with the same unitsPerEm."""
    from fontTools.pens.recordingPen import DecomposingRecordingPen
    from fontTools.pens.ttGlyphPen import TTGlyphPen

    dcmap = donor.getBestCmap()
    dglyphs = donor.getGlyphSet()
    glyf, hmtx = font["glyf"], font["hmtx"]
    order = list(font.getGlyphOrder())
    added = []
    for c in chars:
        src = dcmap.get(ord(c))
        if not src:
            continue
        rec = DecomposingRecordingPen(dglyphs)
        dglyphs[src].draw(rec)
        pen = TTGlyphPen(None)
        rec.replay(pen)
        name = "wd_uni%04X" % ord(c)
        glyf[name] = pen.glyph()
        hmtx[name] = (dglyphs[src].width, 0)
        order.append(name)
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap[ord(c)] = name
        added.append(c)
    font.setGlyphOrder(order)
    glyf.glyphOrder = order
    for name in (n for n in order if n.startswith("wd_uni")):
        glyf[name].recalcBounds(glyf)
        hmtx[name] = (hmtx[name][0], getattr(glyf[name], "xMin", 0))
        if "vmtx" in font:
            upm = font["head"].unitsPerEm
            font["vmtx"][name] = (upm, 0)
    return added


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--font", required=True, help="Noto Sans SC variable or static TTF")
    ap.add_argument("--latin", help="Noto Sans TTF, supplies IPA phonetic symbols")
    ap.add_argument("--extra", action="append", default=[],
                    help="more donor fonts for missing characters (Noto Sans TC, KR, JP)")
    ap.add_argument("--out", default=OUT)
    args = ap.parse_args()

    # Keep the source's timestamp so rebuilding the same font gives the same bytes.
    font = TTFont(args.font, recalcTimestamp=False)
    if "fvar" in font:
        font = instancer.instantiateVariableFont(font, {"wght": 400})
    chars = used_characters()
    cmap = font.getBestCmap()
    missing = sorted(c for c in chars if ord(c) not in cmap)

    opts = subset.Options()
    opts.layout_features = ["kern"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    opts.hinting = False
    opts.desubroutinize = True
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=[ord(c) for c in chars if ord(c) in cmap])
    sub.subset(font)

    for path in ([args.latin] if args.latin else []) + args.extra:
        if not missing:
            break
        donor = TTFont(path)
        if "fvar" in donor:
            axes = {a.axisTag: a.defaultValue for a in donor["fvar"].axes}
            axes["wght"] = 400
            donor = instancer.instantiateVariableFont(donor, axes)
        added = set(add_glyphs(font, donor, missing))
        missing = [c for c in missing if c not in added]
        print("%s: +%d glyphs" % (os.path.basename(path), len(added)), file=sys.stderr)
    if missing:
        print("not in font (%d): %s" % (len(missing), ascii("".join(missing[:200]))), file=sys.stderr)

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    font.save(args.out)
    print("chars: %d, bytes: %d" % (len(chars) - len(missing), os.path.getsize(args.out)), file=sys.stderr)


if __name__ == "__main__":
    main()

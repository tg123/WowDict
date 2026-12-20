"""Release gate: the main project must ship a font covering the addon's text."""

import os
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import release_stage


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def make_font(path, chars):
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.ttGlyphPen import TTGlyphPen

    names = [".notdef"] + ["g%04X" % ord(c) for c in chars]
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap({ord(c): "g%04X" % ord(c) for c in chars})
    fb.setupGlyf({n: TTGlyphPen(None).glyph() for n in names})
    fb.setupHorizontalMetrics({n: (500, 0) for n in names})
    fb.setupHorizontalHeader(ascent=800, descent=-200)
    fb.setupNameTable({"familyName": "Test", "styleName": "Regular"})
    fb.setupOS2()
    fb.setupPost()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fb.save(path)


class CheckFontTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        self.font = os.path.join(self.d, release_stage.FONT)
        write(os.path.join(self.d, "WowDict", "Locale.lua"), 'T = "简体 ab"\n')

    def tearDown(self):
        self.tmp.cleanup()

    def test_missing_font_fails(self):
        problems = release_stage.check_font(self.d)
        self.assertEqual(len(problems), 1)
        self.assertIn("missing", problems[0])

    def test_uncovered_characters_fail(self):
        make_font(self.font, ' "=Tab简')
        problems = release_stage.check_font(self.d)
        self.assertEqual(len(problems), 1)
        self.assertIn("Locale.lua", problems[0])
        self.assertIn("\\u4f53", problems[0])

    def test_covering_font_passes(self):
        make_font(self.font, ' "=Tab简体')
        self.assertEqual(release_stage.check_font(self.d), [])


if __name__ == "__main__":
    unittest.main()

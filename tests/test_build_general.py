"""Offline builder tests using tiny dictionaries and real frequency data."""

import csv
import gzip
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from contextlib import redirect_stderr
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import build_dict
import build_general as general
import difficulty


class DifficultyTests(unittest.TestCase):
    def tearDown(self):
        difficulty.word_level.cache_clear()

    def test_scale_boundaries_and_unknown_words(self):
        for expected, bound in enumerate(difficulty.ZIPF_BOUNDS, 1):
            for frequency, level in ((bound, expected), (bound - 0.01, expected + 1)):
                with self.subTest(frequency=frequency), patch("wordfreq.zipf_frequency", return_value=frequency):
                    difficulty.word_level.cache_clear()
                    self.assertEqual(difficulty.word_level("word", "enUS"), level)
        with patch("wordfreq.zipf_frequency", return_value=0):
            difficulty.word_level.cache_clear()
            self.assertEqual(difficulty.word_level("unlisted", "enUS"), 10)

    def test_real_frequencies_in_every_client_language(self):
        common = {
            "enUS": "the", "deDE": "und", "frFR": "bonjour", "esES": "hola", "esMX": "hola",
            "itIT": "ciao", "ptBR": "obrigado", "ruRU": "\u043f\u0440\u0438\u0432\u0435\u0442",
            "koKR": "\uc0ac\ub78c", "zhCN": "\u5b66\u4e60", "zhTW": "\u5b78\u7fd2",
        }
        for locale, word in common.items():
            with self.subTest(locale=locale):
                self.assertLessEqual(difficulty.word_level(word, locale), 3)
                self.assertEqual(difficulty.word_level("qxzvjkqxzvjk", locale), 10)
        self.assertEqual(difficulty.word_level("hola", "esES,esMX"), difficulty.word_level("hola", "esMX"))
        self.assertEqual(difficulty.word_level("\u5b66\u4e60", "zhCN"), difficulty.word_level("\u5b78\u7fd2", "zhTW"))
        self.assertLess(difficulty.word_level("look forward to", "enUS"),
                        difficulty.word_level("look qxzvjkqxzvjk", "enUS"))


class BuilderTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.enterContext(patch.object(general, "ROOT", str(self.root)))
        self.enterContext(redirect_stderr(io.StringIO()))

    def read_pack(self, name):
        folder = self.root / name
        toc = (folder / (name + ".toc")).read_text(encoding="utf-8")
        self.assertIn("## X-WowDict-Levels: 10\n", toc)
        self.assertIn("wordfreq", toc)
        entries = {}
        for path in folder.glob("*.lua"):
            for line in path.read_text(encoding="utf-8").splitlines():
                if "\t" in line:
                    key, rest = line.split("\t", 1)
                    entries[key] = rest
                    if not rest.startswith("@"):
                        parts = rest.split("\t")
                        self.assertGreaterEqual(len(parts), 3)
                        self.assertIn(int(parts[0]), range(1, 11))
        self.assertTrue(entries)
        return entries

    def json_fixture(self, name, items):
        path = self.root / name
        with gzip.open(path, "wt", encoding="utf-8") as f:
            for item in items:
                f.write(json.dumps(item) + "\n")
        return str(path)

    def test_cedict_and_handedict_grade_both_scripts_and_directions(self):
        trad, simp = "\u5b78\u7fd2", "\u5b66\u4e60"
        line = "%s %s [xue2 xi2] /lernen/\n" % (trad, simp)
        cedict = self.root / "cedict.gz"
        with gzip.open(cedict, "wt", encoding="utf-8") as f:
            f.write(line)
        with patch.object(general, "fetch", return_value=str(cedict)):
            general.build_cedict()
        handedict = self.root / "handedict.u8"
        handedict.write_text(line, encoding="utf-8")
        with patch.object(general, "fetch", return_value=str(handedict)):
            general.build_handedict()
        for locale, word in (("zhCN", simp), ("zhTW", trad)):
            for pack, target in (("CEDICT", "enUS"), ("HanDeDict", "deDE")):
                entry = self.read_pack("WowDict_%s_%s_%s" % (pack, locale, target))[word]
                self.assertEqual(entry, "%d\txue2 xi2\tlernen" % difficulty.word_level(word, locale))
            entry = self.read_pack("WowDict_HanDeDict_deDE_" + locale)["lernen"]
            self.assertEqual(entry, "%d\t\t%s [xue2 xi2]" % (difficulty.word_level("lernen", "deDE"), word))

    def test_wiktionary_direct_packs_keep_phonetics_and_lemma_redirects(self):
        words = {
            "deDE": "lernen", "frFR": "bonjour", "esES": "hola", "itIT": "ciao", "ptBR": "obrigado",
            "ruRU": "\u043f\u0440\u0438\u0432\u0435\u0442", "koKR": "\uc0ac\ub78c",
        }
        paths = {}
        for locales, language in general.WIKTIONARY.items():
            word = words[locales.split(",")[0]]
            paths[language] = self.json_fixture(language + ".gz", [
                {"word": word, "pos": "noun", "sounds": [{"ipa": "/sound/"}],
                 "senses": [{"glosses": ["meaning"]}]},
                {"word": word + "s", "senses": [
                    {"form_of": [{"word": word}], "glosses": ["plural"]}]},
            ])
        with patch.object(general, "fetch", side_effect=lambda url, name: paths[name[7:-9]]):
            general.build_wiktionary(set())
        for locale, word in words.items():
            entries = self.read_pack("WowDict_Wiktionary_%s_enUS" % locale)
            self.assertEqual(entries[word], "%d\tsound\tn. meaning" % difficulty.word_level(word, locale))
            self.assertEqual(entries[word + "s"], "@" + word)

    def test_english_and_pivot_packs_grade_source_not_pivot_or_target(self):
        translations = [
            {"code": "de", "word": "und"}, {"code": "fr", "word": "bonjour"},
            {"code": "es", "word": "hola"}, {"code": "it", "word": "ciao"},
            {"code": "pt", "word": "obrigado"}, {"code": "ru", "word": "\u043f\u0440\u0438\u0432\u0435\u0442"},
            {"code": "ko", "word": "\uc0ac\ub78c"},
            {"code": "zh", "word": "\u5b66\u4e60", "tags": ["Simplified"]},
            {"code": "zh", "word": "\u5b78\u7fd2", "tags": ["Traditional"]},
        ]
        # Deliberately rare English pivot with common translations.
        path = self.json_fixture("English.gz", [
            {"word": "sesquipedalian", "translations": translations}])
        with patch.object(general, "fetch", return_value=path):
            general.build_wiktionary_en()
        for folder in self.root.glob("WowDict_*"):
            entries = self.read_pack(folder.name)
            source = folder.name.split("_")[2]
            for word, entry in entries.items():
                self.assertEqual(int(entry.split("\t")[0]), difficulty.word_level(word, source))
        english = self.read_pack("WowDict_Wiktionary_enUS_frFR")["sesquipedalian"]
        german = self.read_pack("WowDict_Wiktionary_deDE_frFR")["und"]
        self.assertEqual(english.split("\t")[0], "10")
        self.assertEqual(german.split("\t")[0], "1")
        self.assertIn("sesquipedalian: bonjour", german)

    def test_english_levels_use_source_spelling_not_lossy_key(self):
        # English keys drop non-ASCII: café and caf share the key "caf".
        cafe = difficulty.word_level("caf\u00e9", "enUS")
        self.assertLess(cafe, difficulty.word_level("caf", "enUS"))
        fr = [{"code": "fr", "word": "caf\u00e9"}]
        for items, expected in (([{"word": "caf\u00e9", "translations": fr}], cafe),
                                ([{"word": "caf", "translations": fr}, {"word": "caf\u00e9", "translations": fr}], cafe)):
            with self.subTest(words=[i["word"] for i in items]):
                path = self.json_fixture("English.gz", items)
                with patch.object(general, "fetch", return_value=path):
                    general.build_wiktionary_en()
                entry = self.read_pack("WowDict_Wiktionary_enUS_frFR")["caf"]
                self.assertEqual(int(entry.split("\t")[0]), expected)

    def test_russian_pivot_keys_drop_stress_marks(self):
        stressed, plain = "\u0434\u0440\u0430\u043a\u043e\u0301\u043d", "\u0434\u0440\u0430\u043a\u043e\u043d"
        path = self.json_fixture("English.gz", [{"word": "dragon", "translations": [
            {"code": "ru", "word": stressed}, {"code": "fr", "word": "dragon"}]}])
        with patch.object(general, "fetch", return_value=path):
            general.build_wiktionary_en()
        entries = self.read_pack("WowDict_Wiktionary_ruRU_frFR")
        self.assertEqual(list(entries), [plain])
        self.assertEqual(int(entries[plain].split("\t")[0]), difficulty.word_level(plain, "ruRU"))
        self.assertLess(difficulty.word_level(plain, "ruRU"), 10)
        # Translations into Russian keep the stress marks for learners.
        self.assertIn(stressed, self.read_pack("WowDict_Wiktionary_frFR_ruRU")["dragon"])

    def test_japanese_dictionary_is_generated_only_as_a_target(self):
        japanese = "\u30c9\u30e9\u30b4\u30f3"
        path = self.json_fixture("English.gz", [{"word": "dragon", "pos": "noun", "translations": [
            {"code": "ja", "word": japanese}, {"code": "es", "word": "drag\u00f3n"}]}])
        with patch.object(general, "fetch", return_value=path):
            general.build_wiktionary_en()
        english = self.read_pack("WowDict_Wiktionary_enUS_jaJP")
        self.assertIn(japanese, english["dragon"])
        spanish = "WowDict_Wiktionary_esES_jaJP"
        entry = self.read_pack(spanish)["drag\u00f3n"]
        self.assertEqual(entry, "%d\t\tdragon: %s" % (difficulty.word_level("drag\u00f3n", "esES"), japanese))
        toc = (self.root / spanish / (spanish + ".toc")).read_text(encoding="utf-8")
        self.assertIn("## X-WowDict-Source: esES,esMX\n", toc)
        self.assertIn("## X-WowDict-Target: jaJP\n", toc)
        self.assertFalse(list(self.root.glob("WowDict_*_jaJP_*")))

    def test_coverage_matrix_recognizes_wordfreq_credits(self):
        import coverage
        path = self.json_fixture("English.gz", [
            {"word": "dragon", "translations": [
                {"code": "de", "word": "Drache"}, {"code": "fr", "word": "dragon"},
                {"code": "ja", "word": "\u30c9\u30e9\u30b4\u30f3"}]}])
        with patch.object(general, "fetch", return_value=path):
            general.build_wiktionary_en()
        out = io.StringIO()
        with patch.object(coverage, "ROOT", str(self.root)), patch("sys.stdout", out):
            coverage.main()
        rows = {line.split(" | ")[0].strip("| *"): line.split(" | ")[1:] for line in out.getvalue().splitlines()[2:]}
        locales = coverage.TARGET_LOCALES
        self.assertNotIn("?", out.getvalue())
        self.assertEqual(rows["enUS"][locales.index("frFR")].strip(" |"), "W")
        self.assertEqual(rows["deDE"][locales.index("frFR")].strip(" |"), "w")
        self.assertEqual(rows["enUS"][locales.index("jaJP")].strip(" |"), "W")
        self.assertEqual(rows["deDE"][locales.index("jaJP")].strip(" |"), "w")
        self.assertNotIn("jaJP", rows)

    def test_pinyin_and_ipa_drop_source_notation(self):
        for raw, expected in (("yi1 lu:4", "yi1 lü4"), ("Lu:3 shun4", "Lü3 shun4"), ("xx5 xx5", "")):
            with self.subTest(raw=raw):
                self.assertEqual(general.clean_pinyin(raw), expected)
        for raw, expected in (
            ("/ˈlɛŋən /", "ˈlɛŋən"),
            ("/ɹʌt/ [ɹʌʔ]", "ɹʌt"),
            ("/ˈɡɹoɪ̯n/ ~ /ˈɡɹɔɪ̯n/", "ˈɡɹoɪ̯n ~ ˈɡɹɔɪ̯n"),
            ("[ˈaːbən(t)s]", "ˈaːbən(t)s"),
        ):
            with self.subTest(raw=raw):
                self.assertEqual(general.clean_ipa(raw), expected)

    def test_ecdict_phonetics_restore_lost_glyphs(self):
        for word, raw, expected in (
            ("discerning", r"di's\\\\:niŋ", "di'sә:niŋ"),
            ("verbalizable", r"'v\\\\ : bәlaizәbl", "'vә:bәlaizәbl"),
            ("wigmaker", "'wi^,meikә(r)", "'wig,meikә(r)"),
            ("faired", "f?әd", "fєәd"),
            ("skimobile", "'ski:mә?bi:l", "'ski:mәubi:l"),
            ("washday", "'wɔʃdei; (?@) 'wɔ:-", "'wɔʃdei; (US) 'wɔ:-"),
            ("hask", "dj:hæsk", "hæsk"),
            ("pinned", "['pind]", "'pind"),
        ):
            with self.subTest(word=word):
                self.assertEqual(build_dict.clean_phonetic(raw, word), expected)

    def test_ecdict_phonetics_tell_short_u_from_j(self):
        for word, raw, expected in (
            ("snowplow", "'snәjplaj", "'snәuplau"),
            ("goodwood", "'gjdwjd", "'gudwud"),
            ("eurocurrency", "'jjәrәj,kʌrәnsi", "'juәrәu,kʌrәnsi"),
            ("nobeing", "'nәj'bi:iŋ", "'nәu'bi:iŋ"),
            ("festivalgoer", "'festәvəl,gәjә(r)", "'festәvəl,gәuә(r)"),
            ("flowerbed", "'flajәbed", "'flauәbed"),
            ("dirt-poor", r"'d\\\\:t'pjә(r)", "'dә:t'puә(r)"),
            ("plurally", "'pljәrәli", "'pluәrәli"),
            ("visualist", "'vizjjәlist, -ʒjә-", "'vizjuәlist, -ʒuә-"),
            ("shoyu", "'ʃәjju:", "'ʃәuju:"),
        ):
            with self.subTest(word=word):
                self.assertEqual(build_dict.clean_phonetic(raw, word), expected)
        for word, raw in (
            ("yes", "jes"), ("puritan", "'pjuәritn"), ("georgia", "'dʒɔ:dʒjә"), ("billionth", "'biljәnθ"),
            ("monsieur", "mә'sjә:"), ("adios", "ɑ:'djәus"), ("lumberyard", "'lʌmbәjɑ:d"),
            ("himalayan", "hi'mɒlәjәn"), ("oil-soluble", "'ɔɪlsɒlj'ʊbl"), ("eluted", "ɪ'l(j)uːt"),
        ):
            with self.subTest(word=word):
                self.assertEqual(build_dict.clean_phonetic(raw, word), raw)

    def test_ecdict_regrades_english_and_preserves_inflections_and_phrases(self):
        path = self.root / "ecdict.csv"
        fields = ["word", "phonetic", "translation", "exchange", "collins", "oxford", "tag", "bnc", "frq"]
        rows = [
            {"word": "the", "frq": "999999"},
            {"word": "sesquipedalian", "frq": "1"},
            {"word": "grow", "frq": "100", "exchange": "p:grew"},
            {"word": "grew", "frq": "100", "exchange": "0:grow"},
            {"word": "look forward to", "collins": "1"},
        ]
        with path.open("w", encoding="utf-8", newline="") as f:
            writer = csv.DictWriter(f, fieldnames=fields)
            writer.writeheader()
            for row in rows:
                writer.writerow(dict({"phonetic": "sound", "translation": "meaning"}, **row))
        build_dict.build(str(path), str(self.root / "WowDict_ECDICT_enUS_zhCN"), reverse_dir=None)
        entries = self.read_pack("WowDict_ECDICT_enUS_zhCN")
        self.assertEqual(entries["the"].split("\t")[0], "1")
        self.assertEqual(entries["sesquipedalian"].split("\t")[0], "10")
        self.assertEqual(entries["grow"], entries["grew"])
        self.assertEqual(entries["look forward to"],
                         "%d\tsound\tmeaning" % difficulty.word_level("look forward to", "enUS"))
        for word in ("the", "grow", "look forward to"):
            self.assertEqual(int(entries[word].split("\t")[0]), difficulty.word_level(word, "enUS"))


if __name__ == "__main__":
    unittest.main()

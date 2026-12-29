# WowDict

**English** · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Hover-to-translate for World of Warcraft: hold **Alt** and point at any word in the game's UI to see its translation, in the style of the classic desktop "screen word lookup" dictionaries. It works between all eleven WoW client languages, with Japanese available as an additional translation target.

One package runs on every current client: Retail, WoW Forever (including its gamepad UI), Classic Era / Anniversary and the Classic progression realms.

## Features

- Translates the word under the cursor in tooltips, quest and gossip text, chat, nameplates and the rest of the UI. Chinese text, which has no spaces, is segmented around the character under the cursor.
- **WoW names**: official names of items, spells, NPCs, zones and factions in every client language, taken from the game's own data. For example, Stormwind City → 暴风城 / Sturmwind / Ventormenta. Words that only exist in WoW are learned from those names (Nightsaber → 夜刃豹) and tagged as WoW coinages.
- **WoW slang**: a hand-written glossary of player jargon in every client language. It covers roles, pulls, loot rules, boosting, gold raids and PvP. For example, boost → 代练 / 쩔 / буст, and pug → 野团 / 공팟 / рандом.
- **Dictionary window** (minimap button or `/wd`): suggestions as you type, the full entry beside the list, and reverse search from the translation language back to the game's language.
- **Word list**: hover a word for two seconds, or click the star next to it in the dictionary window, to add it to your word list with the sentence it appeared in. Unknown compounds that can be split into known words are saved under the original word, with meanings for each part. Export the list as CSV (word, translation, context) for flashcard apps or spreadsheets, and import that CSV or a plain list with one word per line.
- **Flashcards**: a small movable card on screen goes through your word list while you play (word list tab or settings). It shows the word with the sentence you met it in; the translation follows a few seconds later, so you can recall it first. Set how often the word changes, how long it stays and when the translation appears. Point at the card to hold it and answer "I know it" or "Not yet": known words come up less often. Click it to see the translation now, and again to open the dictionary entry.
- **Quiz**: pick the translation of a word from your word list out of four answers (word list tab or a key binding). The wrong answers come from your list and the dictionaries, with a similar part of speech and difficulty. Choose how many words a round has (5, 10, 20 or all). Each is asked once; the end shows your score and the words you missed. Your answers also count for the flashcards: words you get right come up less often.
- **Tooltip panel**: a small panel beside tooltips lists the WoW names and WoW-only words they contain, with no hovering needed. It also works with the gamepad.
- Lookup order and word forms:
  - Phrases ("look forward to") and whole names ("Thunder Bluff") are matched before single words.
  - Inflections are reduced (wolves → wolf, went → go).
  - Unknown words glued from two known words are split (Thistlefur → thistle + fur).
- Difficulty levels: all general dictionaries rate the words of every language from 1 (most common) to 10 (rarest), with the same method. Each dictionary has a slider in settings that hides words below your level. WoW names, coinages and player jargon have no level. See "How difficulty levels are made" below.
- Each dictionary can be turned off in settings; a disabled pack is never loaded.
- The interface follows the translation language, or can be set separately. It supports all eleven client languages and Japanese, with a bundled font for every script.
- Read-only and taint-free: WowDict uses its own popup and panels and never changes Blizzard or secure frames. It defines no globals except those WoW requires.

## Usage

| | |
|---|---|
| Hold Alt + hover | Show the translation of the word under the cursor |
| `/wd [word]` | Open the dictionary window (and look the word up) |

Everything else is in the settings window: the gear in the dictionary window, or right-click the minimap button. Settings cover the lookup key, text sources, tooltip panel, languages, dictionaries and their difficulty, and the minimap button.

Tooltips disappear when the mouse leaves their owner. To read one at leisure, bind **Pin** (Key Bindings → AddOns → WowDict); it copies the tooltip into the reader, where every word can be hovered.

### Gamepad (WoW Forever)

Bind **Pin**, **Next word** and **Previous word** to controller buttons (Key Bindings → AddOns → WowDict):
- **Pin** copies the visible tooltip, or the selected element's text, into the reader.
- **Next word** and **Previous word** step through its words.

## Languages and dictionaries

WowDict reads the game's language from the client. You choose the translation language in settings, from any language with installed packs. Only the packs for that pair are loaded. Install WowDict and a language pack ("WowDict: Any → <language>" on CurseForge); an installed language is chosen automatically. Without a language pack, word lookup stays off until you install one.

Japanese (`jaJP`) is a separate general dictionary pack, not a WoW client language. Its translations come from Wiktionary via kaikki.org, and `/wd` accepts Japanese for reverse lookup. Blizzard uses some Japanese Warcraft names in other products (for example, Stormwind is 「ストームウィンド」 in [Hearthstone](https://hearthstone.blizzard.com/ja-jp/news/23706628)); those are not WoW client translations and are not imported. When the game-name index or slang glossary recognizes a WoW term but the Japanese dictionary has no translation, WowDict labels it as untranslated. Install it from CurseForge as "WowDict: Any → 日本語".

| Packs | Source | License |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): English ↔ Chinese, with difficulty levels | MIT definitions; CC BY-SA 4.0 frequency levels/ranking |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): Chinese → English | CC BY-SA 4.0 |
| `WowDict_HanDeDict_{zhCN,zhTW}_deDE`, `..._deDE_{zhCN,zhTW}` | [HanDeDict](https://github.com/zydeo/HanDeDict): Chinese ↔ German | CC BY-SA |
| `WowDict_Wiktionary_<source>_<target>` | [Wiktionary](https://www.wiktionary.org/) via [kaikki.org](https://kaikki.org/), in three groups: German, French, Spanish, Italian, Portuguese, Russian and Korean → English; English → other languages; other pairs, including non-English → Japanese, linked through English translation tables | CC BY-SA |
| `WowDict_WoW_<lang>`, `WowDict_WoWNames_<lang>` | Official names of items, spells, NPCs, zones and factions from the game data of every product, in all 11 client languages | Blizzard Entertainment |
| `WowDict_Glossary` | Hand-written WoW slang and player jargon in all 11 client languages | MIT |

### Coverage

General dictionaries per language pair. Rows are the game's language and columns the translation language.

Codes: E = ECDICT, C = CC-CEDICT, H = HanDeDict, W = Wiktionary, w = Wiktionary linked through English translation tables, WoW = official WoW names. The WoW slang glossary covers pairs between client languages. Regenerate with `uv run tools/coverage.py`.

| source \ target | enUS | deDE | esES | esMX | frFR | itIT | koKR | ptBR | ruRU | zhCN | zhTW | jaJP |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **enUS** | — | W WoW | W WoW | W WoW | W WoW | W WoW | W WoW | W WoW | W WoW | E WoW | W WoW | W |
| **deDE** | W WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | H WoW | H WoW | w |
| **esES** | W WoW | w WoW | — | WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w |
| **esMX** | W WoW | w WoW | WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w |
| **frFR** | W WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w |
| **itIT** | W WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w |
| **koKR** | W WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w WoW | w |
| **ptBR** | W WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w |
| **ruRU** | W WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w |
| **zhCN** | C WoW | H WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | WoW | w |
| **zhTW** | C WoW | H WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | WoW | — | w |

WoW names are matched through game IDs:
- `WowDict_WoW_<source>` maps names to IDs.
- `WowDict_WoWNames_<target>` maps IDs to names.

So any of the 110 pairs between client languages needs just two packs for official names. Words learned from names are included for Chinese and Korean targets.

### How difficulty levels are made

Levels measure how **common** a word is in its own language, estimated from corpus word frequency. They are not learner or exam levels such as CEFR or HSK. `tools/difficulty.py` computes them at build time, with the same method for every language and every general dictionary:

1. **The source word is rated, not its translation.** A word is rated in the language it is written in (the game text's language). A German word has the same level in German → Chinese and German → French dictionaries; dictionaries linked through English never use the English word between them.
2. **Frequency data:** [wordfreq 3.1.1](https://github.com/rspeer/wordfreq), which combines several corpora (Wikipedia, subtitles, news, web text and more, depending on the language). Each language uses its own list. Spanish (esES/esMX) shares one list, as do Simplified and Traditional Chinese (wordfreq maps Traditional characters to Simplified ones).
3. **Zipf scale:** wordfreq gives frequency as a Zipf value, the base-10 logarithm of occurrences per billion words. Zipf 6 is about once per thousand words and Zipf 3 once per million; each step of 1 is a factor of ten.
4. **Levels:** the same bounds apply to every language:

   | Level | Zipf | At least once per |
   |---|---|---|
   | 1 | ≥ 5.5 | 3,200 words |
   | 2 | 5.0–5.5 | 10,000 words |
   | 3 | 4.7–5.0 | 20,000 words |
   | 4 | 4.4–4.7 | 40,000 words |
   | 5 | 4.1–4.4 | 80,000 words |
   | 6 | 3.8–4.1 | 160,000 words |
   | 7 | 3.5–3.8 | 320,000 words |
   | 8 | 3.2–3.5 | 640,000 words |
   | 9 | 3.0–3.2 | 1,000,000 words |
   | 10 | < 3.0, or not in the list | rarer |

5. **Phrases and word forms:** phrases ("look forward to") use wordfreq's combined estimate for their words; Chinese is first segmented with jieba and Korean with MeCab. Inflected forms that redirect to a base word ("went" → "go") show the base word's entry and level. In the English–Chinese dictionary, inflected forms with their own entry take the easier of their own level and the base word's.
6. **Reverse lookup:** the Chinese → English reverse dictionary ranks English candidates by the same levels and leaves out level 10 words.

WoW slang, official WoW names and WoW coinages have no level, so the slider never hides them.

Known limits:
- The bounds are absolute, not ranks within each language. Languages with many inflected or compound forms (German, Russian, Korean) spread a word's frequency over its forms, so their words can rate harder than equally basic English words. Compare levels within one language.
- Words missing from the frequency list are level 10, even when the list merely lacks them.
- Frequency reflects general text: words that are everyday in WoW but rare elsewhere are rated by their general frequency.

### Pack format

Dictionaries are separate load-on-demand addons named after their data source. Each declares its role and languages in its TOC:

```
## X-WowDict-Pack: general | reverse | glossary | wow-index | wow-names
## X-WowDict-Source: enUS      (game text language; comma list or * allowed)
## X-WowDict-Target: zhCN      (translation language; comma list or * allowed)
## X-WowDict-Credit: ECDICT    (data source, shown in settings)
## X-WowDict-License: MIT
## X-WowDict-Levels: 10        (optional: entries carry difficulty 1..N)
## X-WowDict-Priority: 20      (lower is consulted and shown first)
```

Pack data reaches WowDict through Blizzard's `EventRegistry`, so WowDict needs no globals of its own:
- Dictionary buckets: `EventRegistry:TriggerEvent("WowDict.Pack", addonName, bucket, text)`.
- Glossaries: `"WowDict.Glossary"`. `WowDict_Glossary/Glossary.lua` holds a list of concepts, each mapping a locale to `"terms | explanation"`. WowDict turns it into source term → target terms and explanation for the active pair.
- Key bindings: `Bindings.xml` triggers `"WowDict.Binding"`.

The only globals are those WoW requires: `WowDictDB` (saved variables), `SLASH_WOWDICT1/2` and `BINDING_*`.

## Development

Generated packs and the font are not in git; the release workflow builds them.

```sh
luajit ci/run.lua               # offline tests (or lua5.1); data tests run when packs are built
uv run --with 'wordfreq[cjk]==3.1.1' python -m unittest discover -s tests -p 'test_*.py'
luacheck .
uv run tools/build_dict.py      # ECDICT
uv run tools/build_wow.py       # game data for all locales (wago.tools, ~1 GB of downloads)
uv run tools/build_general.py   # CC-CEDICT, HanDeDict, Wiktionary; installs wordfreq + CJK dependencies
uv run --with fonttools tools/build_font.py --font NotoSansSC.ttf --latin NotoSans.ttf --extra NotoSansTC.ttf --extra NotoSansKR.ttf --extra NotoSansJP.ttf
uv run tools/textnorm.py        # after changing normalisation: regenerates WowDict/TextData.lua and test cases
```

### In-game tests

`WowDict/InGameTests.lua` is listed in the `#@debug@` block of `WowDict.toc`. The packager strips it from releases, so it only exists in a git checkout copied into `Interface/AddOns`. There, `/wowdicttest [filter]` (or `/wdt`) runs the tests inside the real client, without stubs:
- the no-globals check;
- the bundled font;
- pack loading for the current language pair;
- every installed dictionary: its metadata, then loading each pack, its difficulty levels and a common word. Packs outside the current pair are dropped again to save memory, so `/reload` before changing languages;
- dictionary, glossary and WoW-name lookups;
- the cursor sweeping every word of wrapped text in each justification;
- wrapping checked against the client's own line count;
- Chinese character hits;
- tooltips, windows and key bindings.

The tests start once the bundled font has loaded, which can take a moment after login. Results go to chat and to a log window you can copy from.

### Building your own copy

On pull requests, the required `test` check includes a dry-run build of the main release ZIP. It checks that the files listed in the `WowDict` and `WowDict_Glossary` manifests ship in the ZIP and runs `wowlua-ls` on both extracted addons. Missing files and lint errors block merges; lint warnings don't. Release runs still report lint warnings without blocking uploads. Pull requests also run `luacheck` on source.

Releases are published on [CurseForge](https://www.curseforge.com/wow/addons/wowdict), with one project per translation language. To build from source instead, you need Python with [uv](https://docs.astral.sh/uv/) and git 2.29 or newer (the repository uses SHA-256 object IDs):

```sh
git clone https://github.com/tg123/WowDict.git && cd WowDict
uv run tools/build_dict.py      # ECDICT
uv run tools/build_wow.py       # WoW names for all locales
uv run tools/build_general.py   # CC-CEDICT, HanDeDict, Wiktionary
```

Then build the font from the Noto fonts on [Google Fonts](https://github.com/google/fonts/tree/main/ofl) (Noto Sans SC, TC, KR, JP and Noto Sans), as in `.github/workflows/release.yml`:

```sh
uv run --with fonttools tools/build_font.py --font NotoSansSC.ttf --latin NotoSans.ttf --extra NotoSansTC.ttf --extra NotoSansKR.ttf --extra NotoSansJP.ttf
```

Copy `WowDict`, `WowDict_Glossary`, `WowDict_WoW_<your client language>` and the dictionary packs for your translation language (`WowDict_*_<target>`) into `World of Warcraft/<flavor>/Interface/AddOns`, then restart the game. Client-language targets also use `WowDict_WoWNames_<target>`; Japanese uses the source index and glossary to recognize untranslated WoW terms, with no Japanese names pack. `uv run tools/release_stage.py --out .stage` shows which packs belong to each language.

## License

MIT.
- Dictionary data:
  - ECDICT definitions are MIT.
  - CC-CEDICT, HanDeDict and Wiktionary are CC BY-SA, so packs built from them are CC BY-SA too; see LICENSE.
  - Frequency levels and reverse-lookup rankings derive from wordfreq's CC BY-SA 4.0 data (also in the ECDICT packs); see LICENSE for attribution.
- WoW names are Blizzard Entertainment's game data.
- The bundled font is derived from Noto Sans SC, TC, KR, JP and Noto Sans, under the SIL Open Font License 1.1; see `WowDict/Fonts/OFL.txt`.

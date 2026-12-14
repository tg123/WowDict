# WowDict

屏幕取词 for World of Warcraft — hold **Alt** and hover any word in the UI to see its translation, like 金山词霸. Built first for English → Chinese, with a plug-in dictionary system for other language pairs.

Works on every current client from one package: Retail, WoW Forever (including the gamepad UI), Classic Era / Anniversary and the Classic progression realms.

## Features

- Word under the cursor in tooltips, quest and gossip text, chat, nameplates and the rest of the UI.
- **WoW words vs. English words**: official Chinese names for ~280k items, spells, NPCs, zones and factions (taken from the game's own enUS/zhCN data), translations of WoW-only words learned from those names (Nightsaber → 夜刃豹), and a "WoW 造词" tag on words that are not real English.
- **Dictionary window** (minimap button or `/wd`): suggestions as you type, the full entry beside the list, and reverse search from Chinese (你 → you, 夜刃豹 → Nightsaber).
- **Tooltip panel**: a small panel beside tooltips lists the WoW names and WoW-only words they contain, with no hovering needed (works with the gamepad too).
- Phrases ("look forward to") and whole names ("Thunder Bluff") are matched before single words; inflections are reduced (wolves → wolf, went → go); unknown glued words are split (Thistlefur → thistle + fur).
- ~210k-entry general English–Chinese dictionary from [ECDICT](https://github.com/skywind3000/ECDICT), each word rated 1 (most common) to 10 (rarest) by corpus frequency.
- Difficulty is a per-dictionary setting: packs that declare `X-WowDict-Levels` get a slider in settings, and words below the chosen level are not shown.
- Each dictionary can be turned off in settings; a disabled pack is not loaded.
- Read-only and taint-free: WowDict uses its own popup and panels and never modifies Blizzard or secure frames.

## Usage

| | |
|---|---|
| Hold Alt + hover | Show the translation of the word under the cursor |
| `/wd [word]` | Open the dictionary window (and look up the word) |

Everything else (lookup key, text sources, tooltip panel, dictionaries and their difficulty, minimap button) is in the settings window: the gear in the dictionary window, or right-click the minimap button. Tooltips disappear when the mouse leaves their owner, so bind **Pin** (Key Bindings → AddOns → WowDict) to copy a tooltip into the reader, where every word can be hovered.

### Gamepad (WoW Forever)

Bind **Pin**, **Next word** and **Previous word** to controller buttons (Key Bindings → AddOns → WowDict): Pin copies the visible tooltip (or the selected element's text) into the reader, and Next/Previous step through its words.

## Dictionary packs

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

WowDict picks the source language from the game client, the target in settings (any language with installed packs), and loads only matching packs. The interface follows the target language unless set separately; all eleven client languages are translated, and one bundled font covers every script.

| Packs | Source | License |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT) English ↔ Chinese, with difficulty levels | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict) Chinese → English | CC BY-SA 4.0 |
| `WowDict_HanDeDict_{zhCN,zhTW}_deDE`, `..._deDE_{zhCN,zhTW}` | [HanDeDict](https://github.com/zydeo/HanDeDict) Chinese ↔ German | CC BY-SA |
| `WowDict_Wiktionary_<source>_<target>` | [Wiktionary](https://www.wiktionary.org/) via [kaikki.org](https://kaikki.org/): German, French, Spanish, Italian, Portuguese, Russian, Korean → English; English → all; other pairs linked through English translation tables | CC BY-SA |
| `WowDict_WoW_<lang>`, `WowDict_WoWNames_<lang>` | Official names of items, spells, NPCs, zones and factions from the game data of every product, for all 11 client languages | Blizzard Entertainment |
| `WowDict_Glossary` | Hand-written WoW slang and player jargon in all 11 client languages (e.g. boost → 代练 / 쩔 / буст) | MIT |

### Coverage

General dictionaries per language pair (row = game text, column = translation): E = ECDICT, C = CC-CEDICT, H = HanDeDict, W = Wiktionary, w = Wiktionary linked through English translation tables; WoW = official WoW names. Regenerate with `uv run tools/coverage.py`.

| source \ target | enUS | deDE | esES | esMX | frFR | itIT | koKR | ptBR | ruRU | zhCN | zhTW |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **enUS** | — | W WoW | W WoW | W WoW | W WoW | W WoW | W WoW | W WoW | W WoW | E WoW | W WoW |
| **deDE** | W WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | H WoW | H WoW |
| **esES** | W WoW | w WoW | — | WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW |
| **esMX** | W WoW | w WoW | WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW |
| **frFR** | W WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW |
| **itIT** | W WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w WoW | w WoW |
| **koKR** | W WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW | w WoW |
| **ptBR** | W WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW | w WoW |
| **ruRU** | W WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | w WoW | w WoW |
| **zhCN** | C WoW | H WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | — | WoW |
| **zhTW** | C WoW | H WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | w WoW | WoW | — |

WoW names are matched through game IDs: `WowDict_WoW_<source>` maps names to IDs and `WowDict_WoWNames_<target>` maps IDs to names, so any of the 110 language pairs needs just two packs. Words learned from names (Nightsaber → 夜刃豹) are included for Chinese and Korean targets.

Pack data reaches WowDict through Blizzard's `EventRegistry` (`EventRegistry:TriggerEvent("WowDict.Pack", addonName, bucket, text)`, glossaries via `"WowDict.Glossary"`), and Bindings.xml uses `"WowDict.Binding"`. WowDict defines no globals except those WoW requires: `WowDictDB` (saved variables), `SLASH_WOWDICT1/2` and `BINDING_*`.

## Development

Generated packs and the font are not in git; the release workflow builds them.

```sh
luajit ci/run.lua            # or lua5.1; data tests run when packs are built
luacheck .
uv run tools/build_dict.py      # ECDICT
uv run tools/build_wow.py       # game data for all locales (wago.tools, ~1 GB of downloads)
uv run tools/build_general.py   # CC-CEDICT, HanDeDict, Wiktionary
uv run --with fonttools tools/build_font.py --font NotoSansSC.ttf --latin NotoSans.ttf --extra NotoSansTC.ttf --extra NotoSansKR.ttf
uv run tools/textnorm.py        # after changing normalisation: regenerates WowDict/TextData.lua and test cases
```

Releases (`v*` tags) build everything, package WowDict with the English → Chinese packs, and attach every other pack to the GitHub release as its own zip.
## License

MIT. Dictionary data: ECDICT (MIT); CC-CEDICT, HanDeDict and Wiktionary (CC BY-SA, so packs built from them are CC BY-SA too) — see LICENSE. WoW names are Blizzard Entertainment's game data. The bundled font is derived from Noto Sans SC and Noto Sans, SIL Open Font License 1.1 — see `WowDict/Fonts/OFL.txt`.

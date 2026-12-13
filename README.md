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

Dictionaries are separate load-on-demand addons that declare their language pair in the TOC:

```
## X-WowDict-Pack: general | names
## X-WowDict-Source: enUS      (language of the game text, default: client locale)
## X-WowDict-Target: zhCN      (language of the translations)
## X-WowDict-Priority: 10      (lower is consulted and shown first)
## X-WowDict-Levels: 10        (optional: entries carry difficulty 1..N)
```

WowDict finds installed packs, picks the target language (Chinese if installed, else the first available; selectable in settings), and loads only matching packs. The popup, panels and settings switch to the target language's UI strings and font (`WowDict/Locale.lua`); chat messages stay English because chat fonts cannot render every script.

| Pack | |
|---|---|
| `WowDict_enUS_zhCN` | General English → Chinese (ECDICT), ~12 MB |
| `WowDict_WoW_enUS_zhCN` | Official WoW names, learned WoW words and a hand-written glossary, ~12 MB |
| `WowDict_zhCN_enUS` | Chinese → English reverse index for the dictionary window (`X-WowDict-Pack: reverse`), ~3 MB |

Pack data reaches WowDict through Blizzard's `EventRegistry` (`EventRegistry:TriggerEvent("WowDict.Pack", addonName, bucket, text)`, glossaries via `"WowDict.Glossary"`), and Bindings.xml uses `"WowDict.Binding"`. WowDict defines no globals except those WoW requires: `WowDictDB` (saved variables), `SLASH_WOWDICT1/2` and `BINDING_*`.

## Development

```sh
luajit ci/run.lua          # or lua5.1 ci/run.lua; optional name filter as first argument
luacheck .
python3 tools/build_dict.py                     # ECDICT -> WowDict_enUS_zhCN + WowDict_zhCN_enUS (downloads ecdict.csv)
python3 tools/build_wow.py [--source enUS --target zhCN]   # game data (wago.tools) -> WowDict_WoW_<source>_<target>
uv run --with fonttools tools/build_font.py --font NotoSansSC[wght].ttf --latin NotoSans[wdth,wght].ttf
```

`build_font.py` subsets the Chinese font to the characters used by every `*_zhCN` pack, so run it after the other two. Releases are built by the BigWigs packager from `v*` tags; `.pkgmeta` moves the addon and both packs to the zip root.

## License

MIT. Dictionary data from ECDICT (MIT) — see LICENSE. WoW names are Blizzard Entertainment's game data. The bundled font is derived from Noto Sans SC and Noto Sans, SIL Open Font License 1.1 — see `WowDict/Fonts/OFL.txt`.

# WowDict

屏幕取词 for World of Warcraft — hold **Alt** and hover any English word in the UI to see its Chinese definition, like 金山词霸.

Works on every current client from one package: Retail, WoW Forever (including the gamepad UI), Classic Era / Anniversary and the Classic progression realms.

## Features

- Word under the cursor in tooltips, quest and gossip text, chat, nameplates and the rest of the UI.
- Phrases ("look forward to") and whole names ("Molten Core") are matched before single words.
- Inflections are reduced to the dictionary form (wolves → wolf, stopped → stop, went → go).
- Unknown glued WoW names are split into known words (Thistlefur → thistle + fur).
- About 210k entries from [ECDICT](https://github.com/skywind3000/ECDICT), plus a WoW glossary with official zhCN names (Stormwind → 暴风城, aggro → 仇恨).
- Bundled Chinese font (subset of Noto Sans SC with IPA from Noto Sans), since English clients cannot render Chinese. Chat and settings stay in English for the same reason.
- Read-only and taint-free: WowDict uses its own popup and never modifies Blizzard or secure frames.

## Usage

| | |
|---|---|
| Hold Alt + hover | Show the definition of the word under the cursor |
| `/wd` | Open settings |
| `/wd mod alt\|ctrl\|shift\|none` | Lookup key (`none` = hover only) |
| `/wd source tooltip\|quest\|chat\|nameplate\|ui\|reader on\|off` | Toggle text sources |
| `/wd lookup <word>` | Look up a word in chat |
| `/wd pin` | Copy the current tooltip into the reader window |

Tooltips disappear when the mouse leaves their owner, so bind **Pin** (Key Bindings → AddOns → WowDict) to copy the tooltip into the reader, where every word can be hovered.

### Gamepad (WoW Forever)

The gamepad UI has no mouse cursor. Bind **Pin**, **Next word** and **Previous word** to controller buttons: Pin copies the visible tooltip (or the selected element's text) into the reader, and Next/Previous step through its words with the definition shown below.

## Layout

| Path | |
|---|---|
| `WowDict/` | The addon (hover engine, lookup, UI, settings) |
| `WowDict_Data/` | Load-on-demand dictionary, generated (~12 MB). Loaded a few seconds after login, or on first lookup |
| `tools/build_dict.py` | Regenerates `WowDict_Data` from ECDICT |
| `tools/build_font.py` | Regenerates `WowDict/Fonts/WowDict.ttf` (run after build_dict) |
| `ci/`, `tests/` | Offline test harness with WoW API stubs |

## Development

```sh
luajit ci/run.lua          # or lua5.1 ci/run.lua; optional name filter as first argument
luacheck .
python3 tools/build_dict.py  # downloads ecdict.csv into tools/.cache/ (or pass --csv)
uv run --with fonttools tools/build_font.py --font NotoSansSC[wght].ttf --latin NotoSans[wdth,wght].ttf
```

Releases are built by the BigWigs packager from `v*` tags; `.pkgmeta` moves both addon folders to the zip root.

## License

MIT. Dictionary data from ECDICT (MIT) — see LICENSE. The bundled font is derived from Noto Sans SC and Noto Sans, SIL Open Font License 1.1 — see `WowDict/Fonts/OFL.txt`.

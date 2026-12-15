# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · **Deutsch** · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Übersetzen per Mauszeiger für World of Warcraft: **Alt** gedrückt halten und auf ein beliebiges Wort in der Oberfläche zeigen, schon erscheint die Übersetzung – wie bei den klassischen Bildschirm-Wörterbüchern. Unterstützt werden alle elf WoW-Clientsprachen untereinander, die Wörterbücher kommen als Plug-in-Pakete.

Ein Paket läuft auf allen aktuellen Clients: Retail, WoW Forever (einschließlich der Gamepad-Oberfläche), Classic Era / Anniversary und die Classic-Progressionsserver.

## Funktionen

- Übersetzt das Wort unter dem Mauszeiger in Tooltips, Quest- und Dialogtexten, im Chat, auf Namensplaketten und in der übrigen Oberfläche. Chinesischer Text (ohne Leerzeichen) wird um das Zeichen unter dem Zeiger herum in Wörter zerlegt.
- **WoW-Namen**: offizielle Namen von Gegenständen, Zaubern, NPCs, Gebieten und Fraktionen in allen Clientsprachen, direkt aus den Spieldaten (z. B. Stormwind City → Sturmwind / 暴风城 / Ventormenta). Wörter, die es nur in WoW gibt, werden aus diesen Namen gelernt (Nightsaber → 夜刃豹) und als WoW-Wortschöpfung markiert.
- **WoW-Slang**: ein von Hand geschriebenes Glossar mit Spielerjargon in jeder Clientsprache – Rollen, Pulls, Beuteregeln, Boosts, Goldraids, PvP (z. B. boost → 代练 / 쩔 / буст, Ini, Twink, SuG).
- **Wörterbuchfenster** (Minimap-Knopf oder `/wd`): Vorschläge beim Tippen, der vollständige Eintrag neben der Liste und Rückwärtssuche von der Übersetzungssprache in die Spielsprache.
- **Tooltip-Leiste**: Eine kleine Leiste neben Tooltips listet die enthaltenen WoW-Namen und WoW-Wörter auf, ganz ohne Zeigen – auch mit dem Gamepad.
- Wendungen („look forward to“) und ganze Namen („Thunder Bluff“) werden vor Einzelwörtern erkannt; Beugungsformen werden zurückgeführt (wolves → wolf, went → go); unbekannte zusammengesetzte Wörter werden getrennt (Thistlefur → thistle + fur).
- Schwierigkeitsstufen: Wörterbücher mit bewerteten Wörtern (1 = am häufigsten, 10 = am seltensten) erhalten einen Regler, der Wörter unter deinem Niveau ausblendet.
- Jedes Wörterbuch lässt sich in den Einstellungen abschalten; abgeschaltete Pakete werden nicht geladen.
- Die Oberfläche folgt der Übersetzungssprache oder lässt sich getrennt einstellen. Alle elf Clientsprachen sind übersetzt, eine mitgelieferte Schrift deckt alle Schriftsysteme ab.
- Nur lesend und taint-frei: WowDict nutzt eigene Fenster und verändert nie Blizzard- oder geschützte Frames. Außer den von WoW verlangten gibt es keine globalen Variablen.

## Bedienung

| | |
|---|---|
| Alt halten + zeigen | Übersetzung des Wortes unter dem Mauszeiger |
| `/wd [Wort]` | Wörterbuchfenster öffnen (und das Wort nachschlagen) |

Alles Weitere (Taste, Textquellen, Tooltip-Leiste, Sprachen, Wörterbücher und Schwierigkeit, Minimap-Knopf) steht im Einstellungsfenster: Zahnrad im Wörterbuchfenster oder Rechtsklick auf den Minimap-Knopf.

Tooltips verschwinden, sobald die Maus ihr Element verlässt. Belege **Anheften** mit einer Taste (Tastaturbelegung → AddOns → WowDict): Damit wird der Tooltip in den Leser kopiert, wo sich jedes Wort in Ruhe ansehen lässt.

### Gamepad (WoW Forever)

Belege **Anheften**, **Nächstes Wort** und **Vorheriges Wort** mit Controller-Tasten (Tastaturbelegung → AddOns → WowDict): Anheften kopiert den sichtbaren Tooltip (oder den Text des gewählten Elements) in den Leser, Nächstes/Vorheriges Wort springt darin von Wort zu Wort.

## Sprachen und Wörterbücher

WowDict liest die Spielsprache aus dem Client; die Übersetzungssprache wählst du in den Einstellungen (jede Sprache mit installierten Paketen). Geladen werden nur die Pakete für dieses Sprachpaar. Installiere WowDict und ein Sprachpaket („WowDict: Any → <Sprache>“ auf CurseForge); eine installierte Sprache wird automatisch gewählt. Ohne Sprachpaket bleibt die Wortsuche aus, bis du eines installierst.

| Pakete | Quelle | Lizenz |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): Englisch ↔ Chinesisch, mit Schwierigkeitsstufen | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): Chinesisch → Englisch | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): Chinesisch ↔ Deutsch | CC BY-SA |
| `WowDict_Wiktionary_<Quelle>_<Ziel>` | [Wiktionary](https://www.wiktionary.org/) über [kaikki.org](https://kaikki.org/): jede Sprache → Englisch, Englisch → alle, weitere Paare über englische Übersetzungstabellen verknüpft | CC BY-SA |
| `WowDict_WoW_<Sprache>`, `WowDict_WoWNames_<Sprache>` | Offizielle Namen aus den Spieldaten aller Produkte, in allen 11 Clientsprachen | Blizzard Entertainment |
| `WowDict_Glossary` | Von Hand geschriebener WoW-Slang in allen 11 Clientsprachen | MIT |

Abdeckung je Sprachpaar, Paketformat und Entwicklung: siehe [englische README](README.md).

## Lizenz

MIT. Wörterbuchdaten: ECDICT (MIT); CC-CEDICT, HanDeDict und Wiktionary stehen unter CC BY-SA, daraus erstellte Pakete ebenso. WoW-Namen sind Spieldaten von Blizzard Entertainment. Die mitgelieferte Schrift basiert auf Noto Sans SC / TC / KR und Noto Sans (SIL Open Font License 1.1).

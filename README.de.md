# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · **Deutsch** · [Français](README.fr.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Übersetzen per Mauszeiger für World of Warcraft: **Alt** gedrückt halten und auf ein beliebiges Wort in der Oberfläche zeigen, schon erscheint die Übersetzung – wie bei den klassischen Bildschirm-Wörterbüchern. Unterstützt werden alle elf WoW-Clientsprachen untereinander, die Wörterbücher kommen als Plug-in-Pakete.

Ein Paket läuft auf allen aktuellen Clients: Retail, WoW Forever (einschließlich der Gamepad-Oberfläche), Classic Era / Anniversary und die Classic-Progressionsserver.

## Funktionen

- Übersetzt das Wort unter dem Mauszeiger in Tooltips, Quest- und Dialogtexten, im Chat, auf Namensplaketten und in der übrigen Oberfläche. Chinesischer Text (ohne Leerzeichen) wird um das Zeichen unter dem Zeiger herum in Wörter zerlegt.
- **WoW-Namen**: offizielle Namen von Gegenständen, Zaubern, NPCs, Gebieten und Fraktionen in allen Clientsprachen, direkt aus den Spieldaten (z. B. Stormwind City → Sturmwind / 暴风城 / Ventormenta). Wörter, die es nur in WoW gibt, werden aus diesen Namen gelernt (Nightsaber → 夜刃豹) und als WoW-Wortschöpfung markiert.
- **WoW-Slang**: ein von Hand geschriebenes Glossar mit Spielerjargon in jeder Clientsprache – Rollen, Pulls, Beuteregeln, Boosts, Goldraids, PvP (z. B. boost → 代练 / 쩔 / буст, Ini, Twink, SuG).
- **Wörterbuchfenster** (Minimap-Knopf oder `/wd`): Vorschläge beim Tippen, der vollständige Eintrag neben der Liste und Rückwärtssuche von der Übersetzungssprache in die Spielsprache.
- **Wortliste**: Verweile zwei Sekunden auf einem Wort oder klicke im Wörterbuchfenster auf den Stern daneben, um es mit seinem Satz in die Wortliste aufzunehmen. Die Liste lässt sich als CSV-Text (Wort, Übersetzung, Kontext) für Karteikarten-Apps oder Tabellen exportieren; importieren lassen sich dieses CSV oder eine einfache Liste mit einem Wort pro Zeile.
- **Karteikarten**: Eine kleine verschiebbare Karte geht beim Spielen deine Wortliste durch (im Reiter Wortliste oder in den Einstellungen einschalten). Sie zeigt das Wort mit seinem Satz und ein paar Sekunden später die Übersetzung. Wechselintervall, Anzeigedauer und Verzögerung der Übersetzung sind einstellbar. Zeige auf die Karte, um sie anzuhalten und „Kenne ich“ oder „Noch nicht“ zu wählen: Bekannte Wörter kommen seltener.
- **Quiz**: Wähle für ein Wort aus deiner Wortliste die richtige von vier Übersetzungen (im Reiter Wortliste oder per Tastenbelegung). Die falschen Antworten stammen aus deiner Liste und den Wörterbüchern und ähneln der richtigen in Wortart und Schwierigkeit. Du wählst, wie viele Wörter eine Runde hat (5, 10, 20 oder alle). Jedes kommt einmal dran, am Ende siehst du das Ergebnis und die falsch beantworteten Wörter. Die Antworten zählen auch für die Karteikarten: Richtig beantwortete Wörter kommen seltener.
- **Tooltip-Leiste**: Eine kleine Leiste neben Tooltips listet die enthaltenen WoW-Namen und WoW-Wörter auf, ganz ohne Zeigen – auch mit dem Gamepad.
- Wendungen („look forward to“) und ganze Namen („Thunder Bluff“) werden vor Einzelwörtern erkannt; Beugungsformen werden zurückgeführt (wolves → wolf, went → go); unbekannte zusammengesetzte Wörter werden getrennt (Thistlefur → thistle + fur).
- Schwierigkeitsstufen: Alle allgemeinen Wörterbücher bewerten die Wörter jeder Sprache mit derselben Methode von 1 (am häufigsten) bis 10 (am seltensten). Ein Regler in den Einstellungen blendet Wörter unter deinem Niveau aus. WoW-Namen, WoW-Wortschöpfungen und Spielerjargon haben keine Stufe. Siehe „Wie die Schwierigkeitsstufen entstehen“ unten.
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

Japanisch (`jaJP`) ist ein eigenes allgemeines Wörterbuchpaket, keine WoW-Clientsprache. Die Übersetzungen stammen aus Wiktionary (über kaikki.org), und `/wd` akzeptiert japanische Eingaben für die Rückwärtssuche. Blizzard verwendet in anderen Spielen einige japanische Namen (etwa „ストームウィンド“ für Stormwind in [Hearthstone](https://hearthstone.blizzard.com/ja-jp/news/23706628)); das sind keine Übersetzungen des WoW-Clients und werden nicht übernommen. Erkennt der Namensindex oder das Slang-Glossar einen WoW-Begriff ohne japanische Übersetzung, wird er eigens gekennzeichnet. Installiere dazu „WowDict: Any → 日本語“ von CurseForge.

| Pakete | Quelle | Lizenz |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): Englisch ↔ Chinesisch, mit Schwierigkeitsstufen | Definitionen MIT; Häufigkeitsstufen und -rangfolge CC BY-SA 4.0 |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): Chinesisch → Englisch | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): Chinesisch ↔ Deutsch | CC BY-SA |
| `WowDict_Wiktionary_<Quelle>_<Ziel>` | [Wiktionary](https://www.wiktionary.org/) über [kaikki.org](https://kaikki.org/): jede Sprache → Englisch, Englisch → alle, weitere Paare über englische Übersetzungstabellen verknüpft | CC BY-SA |
| `WowDict_WoW_<Sprache>`, `WowDict_WoWNames_<Sprache>` | Offizielle Namen aus den Spieldaten aller Produkte, in allen 11 Clientsprachen | Blizzard Entertainment |
| `WowDict_Glossary` | Von Hand geschriebener WoW-Slang in allen 11 Clientsprachen | MIT |

Abdeckung je Sprachpaar, Paketformat und Entwicklung: siehe [englische README](README.md).

### Wie die Schwierigkeitsstufen entstehen

Die Stufen geben an, wie **häufig** ein Wort in seiner eigenen Sprache ist, geschätzt aus der Worthäufigkeit in Textkorpora. Es sind keine Lern- oder Prüfungsniveaus wie GER (CEFR) oder HSK. `tools/difficulty.py` berechnet sie beim Bauen der Pakete, mit derselben Methode für jede Sprache und jedes allgemeine Wörterbuch:

1. **Bewertet wird das Ausgangswort, nicht die Übersetzung.** Ein Wort wird in der Sprache bewertet, in der es geschrieben ist (der Sprache des Spieltexts). Ein deutsches Wort hat in den Wörterbüchern Deutsch → Chinesisch und Deutsch → Französisch dieselbe Stufe; über Englisch verknüpfte Wörterbücher verwenden nie das englische Wort dazwischen.
2. **Häufigkeitsdaten:** [wordfreq 3.1.1](https://github.com/rspeer/wordfreq), das mehrere Korpora kombiniert (je nach Sprache Wikipedia, Untertitel, Nachrichten, Webtexte und mehr). Jede Sprache nutzt ihre eigene Liste. Spanisch (esES/esMX) teilt sich eine Liste, ebenso vereinfachtes und traditionelles Chinesisch (wordfreq bildet traditionelle Zeichen auf vereinfachte ab).
3. **Zipf-Skala:** wordfreq gibt die Häufigkeit als Zipf-Wert an, den Zehnerlogarithmus der Vorkommen pro Milliarde Wörter. Zipf 6 entspricht etwa einmal pro tausend Wörter, Zipf 3 einmal pro Million; jeder Schritt von 1 ist ein Faktor zehn.
4. **Stufen:** Für alle Sprachen gelten dieselben Grenzen:

   | Stufe | Zipf | Mindestens einmal pro |
   |---|---|---|
   | 1 | ≥ 5.5 | 3.200 Wörter |
   | 2 | 5.0–5.5 | 10.000 Wörter |
   | 3 | 4.7–5.0 | 20.000 Wörter |
   | 4 | 4.4–4.7 | 40.000 Wörter |
   | 5 | 4.1–4.4 | 80.000 Wörter |
   | 6 | 3.8–4.1 | 160.000 Wörter |
   | 7 | 3.5–3.8 | 320.000 Wörter |
   | 8 | 3.2–3.5 | 640.000 Wörter |
   | 9 | 3.0–3.2 | 1.000.000 Wörter |
   | 10 | < 3.0 oder nicht in der Liste | seltener |

5. **Wendungen und Wortformen:** Wendungen („look forward to“) verwenden die kombinierte Schätzung von wordfreq für ihre Wörter; Chinesisch wird vorher mit jieba und Koreanisch mit MeCab segmentiert. Flektierte Formen, die auf eine Grundform verweisen („went“ → „go“), zeigen Eintrag und Stufe der Grundform. Im Englisch-Chinesisch-Wörterbuch erhalten flektierte Formen mit eigenem Eintrag die leichtere Stufe von eigener Form und Grundform.
6. **Rückwärtssuche:** Das Rückwärtswörterbuch Chinesisch → Englisch sortiert englische Kandidaten nach denselben Stufen und lässt Wörter der Stufe 10 weg.

WoW-Slang, offizielle WoW-Namen und WoW-Wortschöpfungen haben keine Stufe; der Regler blendet sie also nie aus.

Bekannte Grenzen:
- Die Grenzen sind absolut, keine Ränge innerhalb jeder Sprache. Sprachen mit vielen Flexions- oder Kompositaformen (Deutsch, Russisch, Koreanisch) verteilen die Häufigkeit eines Worts auf seine Formen, daher können ihre Wörter schwerer eingestuft werden als gleich einfache englische Wörter. Vergleiche Stufen am besten innerhalb einer Sprache.
- Wörter, die in der Häufigkeitsliste fehlen, erhalten Stufe 10, auch wenn die Liste sie nur nicht enthält.
- Die Häufigkeit spiegelt allgemeine Texte wider: Wörter, die in WoW alltäglich, anderswo aber selten sind, werden nach ihrer allgemeinen Häufigkeit eingestuft.

## Lizenz

MIT. Wörterbuchdaten: ECDICT-Definitionen (MIT); CC-CEDICT, HanDeDict und Wiktionary stehen unter CC BY-SA, daraus erstellte Pakete ebenso. Die Schwierigkeitsstufen (und die Rangfolge der Rückwärtssuche Englisch–Chinesisch) beruhen auf wordfreq-Daten unter CC BY-SA 4.0; siehe LICENSE. WoW-Namen sind Spieldaten von Blizzard Entertainment. Die mitgelieferte Schrift basiert auf Noto Sans SC / TC / KR / JP und Noto Sans (SIL Open Font License 1.1).

# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [Deutsch](README.de.md) · **Français** · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Traduction au survol pour World of Warcraft : maintenez **Alt** et pointez n'importe quel mot de l'interface pour voir sa traduction, à la manière des dictionnaires « de survol d'écran » d'autrefois. Les onze langues des clients WoW sont prises en charge entre elles, avec des dictionnaires sous forme de modules.

Un seul paquet fonctionne sur tous les clients actuels : Retail, WoW Forever (y compris l'interface manette), Classic Era / Anniversary et les royaumes Classic à progression.

## Fonctionnalités

- Traduit le mot sous le curseur dans les infobulles, les textes de quête et de dialogue, la discussion, les barres de nom et le reste de l'interface. Le chinois, écrit sans espaces, est découpé autour du caractère pointé.
- **Noms de WoW** : noms officiels des objets, sorts, PNJ, zones et factions dans toutes les langues du client, tirés des données du jeu (ex. Stormwind City → Hurlevent / 暴风城 / Sturmwind). Les mots propres à WoW sont appris à partir de ces noms (Nightsaber → 夜刃豹) et signalés comme créations de WoW.
- **Argot de WoW** : un glossaire écrit à la main du jargon des joueurs dans chaque langue – rôles, pulls, règles de butin, boost, raids à l'or, JcJ (ex. boost → 代练 / 쩔 / буст, reroll, HV, PU).
- **Fenêtre dictionnaire** (bouton de la minicarte ou `/wd`) : suggestions pendant la saisie, article complet à côté de la liste et recherche inverse depuis la langue de traduction.
- **Panneau d'infobulle** : un petit panneau à côté des infobulles liste les noms et mots propres à WoW qu'elles contiennent, sans survol ; fonctionne aussi à la manette.
- Les expressions (« look forward to ») et les noms entiers (« Thunder Bluff ») passent avant les mots isolés ; les formes fléchies sont ramenées à leur base (wolves → wolf, went → go) ; les mots inconnus composés de deux mots connus sont séparés (Thistlefur → thistle + fur).
- Niveaux de difficulté : les dictionnaires qui notent leurs mots (1 = le plus courant, 10 = le plus rare) ont un curseur qui masque les mots sous votre niveau.
- Chaque dictionnaire peut être désactivé dans les options ; un module désactivé n'est jamais chargé.
- L'interface suit la langue de traduction ou se règle à part. Les onze langues du client sont traduites et une police intégrée couvre toutes les écritures.
- Lecture seule et sans « taint » : WowDict utilise ses propres fenêtres et ne modifie jamais les cadres de Blizzard ni les cadres sécurisés. Aucune variable globale hormis celles exigées par WoW.

## Utilisation

| | |
|---|---|
| Alt + survol | Affiche la traduction du mot sous le curseur |
| `/wd [mot]` | Ouvre la fenêtre dictionnaire (et cherche le mot) |

Tout le reste (touche, sources de texte, panneau d'infobulle, langues, dictionnaires et difficulté, bouton de la minicarte) se trouve dans la fenêtre d'options : l'engrenage de la fenêtre dictionnaire, ou clic droit sur le bouton de la minicarte.

Les infobulles disparaissent quand la souris quitte leur élément. Associez une touche à **Épingler** (Raccourcis → AddOns → WowDict) : l'infobulle est copiée dans le lecteur, où chaque mot peut être survolé à loisir.

### Manette (WoW Forever)

Associez **Épingler**, **Mot suivant** et **Mot précédent** à des boutons de la manette (Raccourcis → AddOns → WowDict) : Épingler copie l'infobulle visible (ou le texte de l'élément sélectionné) dans le lecteur, Mot suivant / précédent s'y déplacent mot par mot.

## Langues et dictionnaires

WowDict lit la langue du jeu depuis le client ; la langue de traduction se choisit dans les options (toute langue dont des modules sont installés). Seuls les modules de cette paire sont chargés. Installez WowDict et un pack de langue (« WowDict: Any → <langue> » sur CurseForge) ; une langue installée est choisie automatiquement. Sans pack de langue, la recherche de mots reste désactivée jusqu'à ce que vous en installiez un.

| Modules | Source | Licence |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT) : anglais ↔ chinois, avec niveaux de difficulté | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict) : chinois → anglais | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict) : chinois ↔ allemand | CC BY-SA |
| `WowDict_Wiktionary_<source>_<cible>` | [Wiktionnaire](https://www.wiktionary.org/) via [kaikki.org](https://kaikki.org/) : chaque langue → anglais, anglais → toutes, autres paires reliées par les tables de traduction anglaises | CC BY-SA |
| `WowDict_WoW_<langue>`, `WowDict_WoWNames_<langue>` | Noms officiels tirés des données de jeu de tous les produits, dans les 11 langues du client | Blizzard Entertainment |
| `WowDict_Glossary` | Argot de WoW écrit à la main, dans les 11 langues du client | MIT |

Couverture par paire de langues, format des modules et développement : voir le [README anglais](README.md).

## Licence

MIT. Données des dictionnaires : ECDICT (MIT) ; CC-CEDICT, HanDeDict et le Wiktionnaire sont sous CC BY-SA, de même que les modules qui en sont issus. Les noms de WoW sont des données de jeu de Blizzard Entertainment. La police intégrée dérive de Noto Sans SC / TC / KR et Noto Sans (SIL Open Font License 1.1).

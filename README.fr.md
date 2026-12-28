# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · **Français** · [Español](README.es.md) · [Italiano](README.it.md) · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Traduction au survol pour World of Warcraft : maintenez **Alt** et pointez n'importe quel mot de l'interface pour voir sa traduction, à la manière des dictionnaires « de survol d'écran » d'autrefois. Les onze langues des clients WoW sont prises en charge entre elles, avec des dictionnaires sous forme de modules.

Un seul paquet fonctionne sur tous les clients actuels : Retail, WoW Forever (y compris l'interface manette), Classic Era / Anniversary et les royaumes Classic à progression.

## Fonctionnalités

- Traduit le mot sous le curseur dans les infobulles, les textes de quête et de dialogue, la discussion, les barres de nom et le reste de l'interface. Le chinois, écrit sans espaces, est découpé autour du caractère pointé.
- **Noms de WoW** : noms officiels des objets, sorts, PNJ, zones et factions dans toutes les langues du client, tirés des données du jeu (ex. Stormwind City → Hurlevent / 暴风城 / Sturmwind). Les mots propres à WoW sont appris à partir de ces noms (Nightsaber → 夜刃豹) et signalés comme créations de WoW.
- **Argot de WoW** : un glossaire écrit à la main du jargon des joueurs dans chaque langue – rôles, pulls, règles de butin, boost, raids à l'or, JcJ (ex. boost → 代练 / 쩔 / буст, reroll, HV, PU).
- **Fenêtre dictionnaire** (bouton de la minicarte ou `/wd`) : suggestions pendant la saisie, article complet à côté de la liste et recherche inverse depuis la langue de traduction.
- **Liste de mots** : survolez un mot pendant deux secondes, ou cliquez sur l'étoile à côté dans la fenêtre dictionnaire, pour l'ajouter à votre liste avec sa phrase. La liste s'exporte en texte CSV (mot, traduction, contexte) pour une application de cartes mémoire ou un tableur ; on peut aussi importer ce CSV ou une simple liste avec un mot par ligne.
- **Cartes mémoire** : une petite carte déplaçable parcourt votre liste de mots pendant que vous jouez (à activer dans l'onglet de la liste ou les options). Elle montre le mot avec sa phrase, puis la traduction quelques secondes plus tard. L'intervalle, la durée d'affichage et le délai de la traduction sont réglables. Survolez la carte pour la retenir et répondre « Je connais » ou « Pas encore » : les mots connus reviennent moins souvent.
- **Quiz** : choisissez la traduction d'un mot de votre liste parmi quatre réponses (onglet de la liste ou raccourci clavier). Les mauvaises réponses viennent de votre liste et des dictionnaires, avec une nature et une difficulté proches. Choisissez le nombre de mots par série (5, 10, 20 ou tous). Chacun est posé une fois ; la fin affiche le score et les mots manqués. Vos réponses comptent aussi pour les cartes mémoire : les mots réussis reviennent moins souvent.
- **Panneau d'infobulle** : un petit panneau à côté des infobulles liste les noms et mots propres à WoW qu'elles contiennent, sans survol ; fonctionne aussi à la manette.
- Les expressions (« look forward to ») et les noms entiers (« Thunder Bluff ») passent avant les mots isolés ; les formes fléchies sont ramenées à leur base (wolves → wolf, went → go) ; les mots inconnus composés de deux mots connus sont séparés (Thistlefur → thistle + fur).
- Niveaux de difficulté : tous les dictionnaires généraux notent les mots de chaque langue de 1 (le plus courant) à 10 (le plus rare), avec la même méthode. Un curseur dans les options masque les mots sous votre niveau. Les noms de WoW, les mots inventés de WoW et l'argot des joueurs n'ont pas de niveau. Voir « Comment les niveaux de difficulté sont calculés » plus bas.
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

Le japonais (`jaJP`) est un pack de dictionnaire général à part, pas une langue du client WoW. Les traductions viennent du Wiktionnaire (via kaikki.org), et `/wd` accepte le japonais pour la recherche inverse. Blizzard utilise certains noms japonais dans d'autres jeux (par exemple « ストームウィンド » pour Stormwind dans [Hearthstone](https://hearthstone.blizzard.com/ja-jp/news/23706628)) ; ce ne sont pas des traductions du client WoW et ils ne sont pas importés. Quand l'index des noms ou le glossaire d'argot reconnaît un terme de WoW sans traduction japonaise, il est signalé comme tel. Installez « WowDict: Any → 日本語 » depuis CurseForge.

| Modules | Source | Licence |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT) : anglais ↔ chinois, avec niveaux de difficulté | Définitions MIT ; niveaux et classement par fréquence CC BY-SA 4.0 |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict) : chinois → anglais | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict) : chinois ↔ allemand | CC BY-SA |
| `WowDict_Wiktionary_<source>_<cible>` | [Wiktionnaire](https://www.wiktionary.org/) via [kaikki.org](https://kaikki.org/) : chaque langue → anglais, anglais → toutes, autres paires reliées par les tables de traduction anglaises | CC BY-SA |
| `WowDict_WoW_<langue>`, `WowDict_WoWNames_<langue>` | Noms officiels tirés des données de jeu de tous les produits, dans les 11 langues du client | Blizzard Entertainment |
| `WowDict_Glossary` | Argot de WoW écrit à la main, dans les 11 langues du client | MIT |

Couverture par paire de langues, format des modules et développement : voir le [README anglais](README.md).

### Comment les niveaux de difficulté sont calculés

Les niveaux indiquent à quel point un mot est **courant** dans sa propre langue, d'après sa fréquence dans des corpus de textes. Ce ne sont pas des niveaux d'apprentissage ou d'examen comme le CECR ou le HSK. `tools/difficulty.py` les calcule à la construction des modules, avec la même méthode pour chaque langue et chaque dictionnaire général :

1. **C'est le mot source qui est noté, pas sa traduction.** Un mot est noté dans la langue où il est écrit (celle du texte du jeu). Un mot allemand a le même niveau dans les dictionnaires allemand → chinois et allemand → français ; les dictionnaires reliés par l'anglais n'utilisent jamais le mot anglais intermédiaire.
2. **Données de fréquence :** [wordfreq 3.1.1](https://github.com/rspeer/wordfreq), qui combine plusieurs corpus (Wikipédia, sous-titres, actualités, textes du Web, etc., selon la langue). Chaque langue utilise sa propre liste. L'espagnol (esES/esMX) partage une liste, de même que le chinois simplifié et traditionnel (wordfreq ramène les caractères traditionnels aux simplifiés).
3. **Échelle de Zipf :** wordfreq exprime la fréquence par une valeur de Zipf, le logarithme décimal du nombre d'occurrences par milliard de mots. Zipf 6 correspond à environ une fois par millier de mots et Zipf 3 à une fois par million ; chaque écart de 1 est un facteur dix.
4. **Niveaux :** les mêmes seuils s'appliquent à toutes les langues :

   | Niveau | Zipf | Au moins une fois tous les |
   |---|---|---|
   | 1 | ≥ 5.5 | 3 200 mots |
   | 2 | 5.0–5.5 | 10 000 mots |
   | 3 | 4.7–5.0 | 20 000 mots |
   | 4 | 4.4–4.7 | 40 000 mots |
   | 5 | 4.1–4.4 | 80 000 mots |
   | 6 | 3.8–4.1 | 160 000 mots |
   | 7 | 3.5–3.8 | 320 000 mots |
   | 8 | 3.2–3.5 | 640 000 mots |
   | 9 | 3.0–3.2 | 1 000 000 mots |
   | 10 | < 3.0 ou absent de la liste | plus rare |

5. **Expressions et formes fléchies :** les expressions (« look forward to ») utilisent l'estimation combinée de wordfreq pour leurs mots ; le chinois est d'abord segmenté avec jieba et le coréen avec MeCab. Les formes fléchies qui renvoient à une forme de base (« went » → « go ») affichent l'entrée et le niveau de la forme de base. Dans le dictionnaire anglais-chinois, les formes fléchies qui ont leur propre entrée prennent le plus facile de leur niveau et de celui de la forme de base.
6. **Recherche inverse :** le dictionnaire inverse chinois → anglais classe les mots anglais candidats selon les mêmes niveaux et écarte ceux de niveau 10.

L'argot de WoW, les noms officiels de WoW et les mots inventés de WoW n'ont pas de niveau : le curseur ne les masque jamais.

Limites connues :
- Les seuils sont absolus et non des rangs propres à chaque langue. Les langues riches en formes fléchies ou composées (allemand, russe, coréen) répartissent la fréquence d'un mot sur ses formes : leurs mots peuvent donc être notés plus difficiles que des mots anglais tout aussi basiques. Mieux vaut comparer les niveaux au sein d'une même langue.
- Les mots absents de la liste de fréquences sont de niveau 10, même si la liste ne fait que les omettre.
- La fréquence reflète des textes généraux : les mots courants dans WoW mais rares ailleurs sont notés selon leur fréquence générale.

## Licence

MIT. Données des dictionnaires : définitions ECDICT (MIT) ; CC-CEDICT, HanDeDict et le Wiktionnaire sont sous CC BY-SA, de même que les modules qui en sont issus. Les niveaux de difficulté (et le classement de la recherche inverse anglais-chinois) proviennent des données de wordfreq sous CC BY-SA 4.0 ; voir LICENSE. Les noms de WoW sont des données de jeu de Blizzard Entertainment. La police intégrée dérive de Noto Sans SC / TC / KR / JP et Noto Sans (SIL Open Font License 1.1).

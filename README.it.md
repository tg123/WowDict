# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · **Italiano** · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Traduzione al passaggio del mouse per World of Warcraft: tieni premuto **Alt** e punta qualsiasi parola dell'interfaccia per vederne la traduzione, come nei classici dizionari «a schermo». Funziona tra tutte le undici lingue dei client di WoW, con dizionari sotto forma di moduli.

Un unico pacchetto funziona su tutti i client attuali: Retail, WoW Forever (compresa l'interfaccia per controller), Classic Era / Anniversary e i reami Classic a progressione.

## Funzionalità

- Traduce la parola sotto il cursore nei suggerimenti, nei testi di missioni e dialoghi, nella chat, nelle targhette dei nomi e nel resto dell'interfaccia. Il cinese, scritto senza spazi, viene segmentato attorno al carattere puntato.
- **Nomi di WoW**: nomi ufficiali di oggetti, incantesimi, PNG, zone e fazioni in tutte le lingue del client, presi dai dati del gioco (es. Stormwind City → Roccavento / 暴风城 / Sturmwind). Le parole che esistono solo in WoW vengono apprese da questi nomi (Nightsaber → 夜刃豹) e indicate come coniazioni di WoW.
- **Gergo di WoW**: un glossario scritto a mano del gergo dei giocatori in ogni lingua: ruoli, pull, regole del bottino, boost, incursioni d'oro, PvP (es. boost → 代练 / 쩔 / буст, farmare, wipe).
- **Finestra dizionario** (pulsante della minimappa o `/wd`): suggerimenti durante la digitazione, la voce completa accanto all'elenco e ricerca inversa dalla lingua di traduzione.
- **Pannello dei suggerimenti**: un piccolo pannello accanto ai suggerimenti elenca i nomi e le parole proprie di WoW che contengono, senza dover puntare; funziona anche con il controller.
- Le espressioni («look forward to») e i nomi completi («Thunder Bluff») vengono cercati prima delle singole parole; le forme flesse vengono ricondotte alla base (wolves → wolf, went → go); le parole sconosciute composte da due parole note vengono separate (Thistlefur → thistle + fur).
- Livelli di difficoltà: i dizionari che valutano le parole (1 = più comune, 10 = più rara) hanno un cursore che nasconde le parole sotto il tuo livello.
- Ogni dizionario può essere disattivato nelle opzioni; un modulo disattivato non viene mai caricato.
- L'interfaccia segue la lingua di traduzione o si imposta a parte. Tutte le undici lingue del client sono tradotte e un carattere incluso copre ogni sistema di scrittura.
- Sola lettura e senza «taint»: WowDict usa finestre proprie e non modifica mai i riquadri di Blizzard né quelli protetti. Nessuna variabile globale oltre a quelle richieste da WoW.

## Uso

| | |
|---|---|
| Alt + passaggio del mouse | Mostra la traduzione della parola sotto il cursore |
| `/wd [parola]` | Apre la finestra dizionario (e cerca la parola) |

Tutto il resto (tasto, fonti di testo, pannello dei suggerimenti, lingue, dizionari e difficoltà, pulsante della minimappa) si trova nella finestra delle opzioni: l'ingranaggio nella finestra dizionario, oppure clic destro sul pulsante della minimappa.

I suggerimenti spariscono quando il mouse lascia il loro elemento. Assegna un tasto a **Fissa** (Comandi → AddOn → WowDict): il suggerimento viene copiato nel lettore, dove puoi puntare ogni parola con calma.

### Controller (WoW Forever)

Assegna **Fissa**, **Parola successiva** e **Parola precedente** ai pulsanti del controller (Comandi → AddOn → WowDict): Fissa copia il suggerimento visibile (o il testo dell'elemento selezionato) nel lettore, Parola successiva / precedente scorrono le sue parole.

## Lingue e dizionari

WowDict legge la lingua del gioco dal client; la lingua di traduzione si sceglie nelle opzioni (qualsiasi lingua con moduli installati). Vengono caricati solo i moduli di quella coppia. Installa WowDict e un pacchetto lingua («WowDict: Any → <lingua>» su CurseForge); una lingua installata viene scelta automaticamente. Senza pacchetto lingua la ricerca delle parole resta disattivata finché non ne installi uno.

| Moduli | Fonte | Licenza |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): inglese ↔ cinese, con livelli di difficoltà | MIT |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): cinese → inglese | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): cinese ↔ tedesco | CC BY-SA |
| `WowDict_Wiktionary_<origine>_<destinazione>` | [Wikizionario](https://www.wiktionary.org/) tramite [kaikki.org](https://kaikki.org/): ogni lingua → inglese, inglese → tutte, altre coppie collegate dalle tabelle di traduzione inglesi | CC BY-SA |
| `WowDict_WoW_<lingua>`, `WowDict_WoWNames_<lingua>` | Nomi ufficiali dai dati di gioco di tutti i prodotti, nelle 11 lingue del client | Blizzard Entertainment |
| `WowDict_Glossary` | Gergo di WoW scritto a mano, nelle 11 lingue del client | MIT |

Copertura per coppia di lingue, formato dei moduli e sviluppo: vedi il [README in inglese](README.md).

## Licenza

MIT. Dati dei dizionari: ECDICT (MIT); CC-CEDICT, HanDeDict e Wikizionario sono CC BY-SA, così come i moduli creati da essi. I nomi di WoW sono dati di gioco di Blizzard Entertainment. Il carattere incluso deriva da Noto Sans SC / TC / KR e Noto Sans (SIL Open Font License 1.1).

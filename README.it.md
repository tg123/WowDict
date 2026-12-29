# WowDict

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [한국어](README.ko.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Español](README.es.md) · **Italiano** · [Português](README.pt-BR.md) · [Русский](README.ru.md)

Traduzione al passaggio del mouse per World of Warcraft: tieni premuto **Alt** e punta qualsiasi parola dell'interfaccia per vederne la traduzione, come nei classici dizionari «a schermo». Funziona tra tutte le undici lingue dei client di WoW, con dizionari sotto forma di moduli.

Un unico pacchetto funziona su tutti i client attuali: Retail, WoW Forever (compresa l'interfaccia per controller), Classic Era / Anniversary e i reami Classic a progressione.

## Funzionalità

- Traduce la parola sotto il cursore nei suggerimenti, nei testi di missioni e dialoghi, nella chat, nelle targhette dei nomi e nel resto dell'interfaccia. Il cinese, scritto senza spazi, viene segmentato attorno al carattere puntato.
- **Nomi di WoW**: nomi ufficiali di oggetti, incantesimi, PNG, zone e fazioni in tutte le lingue del client, presi dai dati del gioco (es. Stormwind City → Roccavento / 暴风城 / Sturmwind). Le parole che esistono solo in WoW vengono apprese da questi nomi (Nightsaber → 夜刃豹) e indicate come coniazioni di WoW.
- **Gergo di WoW**: un glossario scritto a mano del gergo dei giocatori in ogni lingua: ruoli, pull, regole del bottino, boost, incursioni d'oro, PvP (es. boost → 代练 / 쩔 / буст, farmare, wipe).
- **Finestra dizionario** (pulsante della minimappa o `/wd`): suggerimenti durante la digitazione, la voce completa accanto all'elenco e ricerca inversa dalla lingua di traduzione.
- **Elenco parole**: soffermati due secondi su una parola, o fai clic sulla stella accanto nella finestra dizionario, per aggiungerla al tuo elenco con la sua frase. L'elenco si esporta come testo CSV (parola, traduzione, contesto) per app di flashcard o fogli di calcolo; puoi anche importare quel CSV o un semplice elenco con una parola per riga.
- **Flashcard**: una piccola scheda spostabile scorre il tuo elenco parole mentre giochi (attivala nella scheda dell'elenco o nelle opzioni). Mostra la parola con la sua frase e, dopo qualche secondo, la traduzione. Puoi regolare intervallo, durata e ritardo della traduzione. Passa il mouse sulla scheda per fermarla e rispondere «La so» o «Non ancora»: le parole conosciute tornano meno spesso.
- **Quiz**: scegli la traduzione di una parola del tuo elenco tra quattro risposte (scheda dell'elenco o tasto assegnato). Le risposte sbagliate vengono dal tuo elenco e dai dizionari, con categoria grammaticale e difficoltà simili. Scegli quante parole ha ogni turno (5, 10, 20 o tutte). Ognuna viene chiesta una volta; alla fine vedi il punteggio e le parole sbagliate. Le risposte contano anche per le flashcard: le parole indovinate tornano meno spesso.
- **Pannello dei suggerimenti**: un piccolo pannello accanto ai suggerimenti elenca i nomi e le parole proprie di WoW che contengono, senza dover puntare; funziona anche con il controller.
- Le espressioni («look forward to») e i nomi completi («Thunder Bluff») vengono cercati prima delle singole parole; le forme flesse vengono ricondotte alla base (wolves → wolf, went → go); le parole sconosciute composte da due parole note vengono separate (Thistlefur → thistle + fur).
- Livelli di difficoltà: tutti i dizionari generali valutano le parole di ogni lingua da 1 (più comune) a 10 (più rara) con lo stesso metodo. Un cursore nelle opzioni nasconde le parole sotto il tuo livello. I nomi di WoW, le parole inventate di WoW e il gergo dei giocatori non hanno livello. Vedi «Come vengono calcolati i livelli di difficoltà» più sotto.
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

Il giapponese (`jaJP`) è un pacchetto di dizionario generale a sé, non una lingua del client di WoW. Le traduzioni provengono dal Wikizionario (tramite kaikki.org), e `/wd` accetta il giapponese per la ricerca inversa. Blizzard usa alcuni nomi giapponesi in altri giochi (ad esempio «ストームウィンド» per Stormwind in [Hearthstone](https://hearthstone.blizzard.com/ja-jp/news/23706628)); non sono traduzioni del client di WoW e non vengono importati. Quando l'indice dei nomi o il glossario del gergo riconosce un termine di WoW senza traduzione giapponese, viene segnalato come tale. Installa «WowDict: Any → 日本語» da CurseForge.

| Moduli | Fonte | Licenza |
|---|---|---|
| `WowDict_ECDICT_enUS_zhCN`, `WowDict_ECDICT_Reverse_enUS_zhCN` | [ECDICT](https://github.com/skywind3000/ECDICT): inglese ↔ cinese, con livelli di difficoltà | Definizioni MIT; livelli e ordinamento di frequenza CC BY-SA 4.0 |
| `WowDict_CEDICT_zhCN_enUS`, `..._zhTW_enUS` | [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict): cinese → inglese | CC BY-SA 4.0 |
| `WowDict_HanDeDict_*` | [HanDeDict](https://github.com/zydeo/HanDeDict): cinese ↔ tedesco | CC BY-SA |
| `WowDict_Wiktionary_<origine>_<destinazione>` | [Wikizionario](https://www.wiktionary.org/) tramite [kaikki.org](https://kaikki.org/): ogni lingua → inglese, inglese → tutte, altre coppie collegate dalle tabelle di traduzione inglesi | CC BY-SA |
| `WowDict_WoW_<lingua>`, `WowDict_WoWNames_<lingua>` | Nomi ufficiali dai dati di gioco di tutti i prodotti, nelle 11 lingue del client | Blizzard Entertainment |
| `WowDict_Glossary` | Gergo di WoW scritto a mano, nelle 11 lingue del client | MIT |

Copertura per coppia di lingue, formato dei moduli e sviluppo: vedi il [README in inglese](README.md).

### Come vengono calcolati i livelli di difficoltà

I livelli indicano quanto una parola è **comune** nella sua lingua, in base alla frequenza nei corpora di testi. Non sono livelli di apprendimento o d'esame come il QCER o l'HSK. `tools/difficulty.py` li calcola durante la creazione dei moduli, con lo stesso metodo per ogni lingua e ogni dizionario generale:

1. **Si valuta la parola di partenza, non la traduzione.** Una parola viene valutata nella lingua in cui è scritta (quella del testo di gioco). Una parola tedesca ha lo stesso livello nei dizionari tedesco → cinese e tedesco → francese; i dizionari collegati tramite l'inglese non usano mai la parola inglese intermedia.
2. **Dati di frequenza:** [wordfreq 3.1.1](https://github.com/rspeer/wordfreq), che combina diversi corpora (Wikipedia, sottotitoli, notizie, testi web e altro, secondo la lingua). Ogni lingua usa la propria lista. Lo spagnolo (esES/esMX) condivide una lista, così come il cinese semplificato e tradizionale (wordfreq converte i caratteri tradizionali in semplificati).
3. **Scala Zipf:** wordfreq esprime la frequenza come valore Zipf, il logaritmo in base 10 delle occorrenze per miliardo di parole. Zipf 6 corrisponde a circa una volta ogni mille parole e Zipf 3 a una volta per milione; ogni passo di 1 è un fattore dieci.
4. **Livelli:** per tutte le lingue valgono le stesse soglie:

   | Livello | Zipf | Almeno una volta ogni |
   |---|---|---|
   | 1 | ≥ 5.5 | 3.200 parole |
   | 2 | 5.0–5.5 | 10.000 parole |
   | 3 | 4.7–5.0 | 20.000 parole |
   | 4 | 4.4–4.7 | 40.000 parole |
   | 5 | 4.1–4.4 | 80.000 parole |
   | 6 | 3.8–4.1 | 160.000 parole |
   | 7 | 3.5–3.8 | 320.000 parole |
   | 8 | 3.2–3.5 | 640.000 parole |
   | 9 | 3.0–3.2 | 1.000.000 parole |
   | 10 | < 3.0 o assente dalla lista | più rara |

5. **Locuzioni e forme flesse:** le locuzioni («look forward to») usano la stima combinata di wordfreq per le loro parole; prima il cinese viene segmentato con jieba e il coreano con MeCab. Le forme flesse che rimandano a una forma base («went» → «go») mostrano la voce e il livello della forma base. Nel dizionario inglese-cinese, le forme flesse con una voce propria prendono il più facile tra il proprio livello e quello della forma base.
6. **Ricerca inversa:** il dizionario inverso cinese → inglese ordina le parole inglesi candidate secondo gli stessi livelli ed esclude quelle di livello 10.

Il gergo di WoW, i nomi ufficiali di WoW e le parole inventate di WoW non hanno livello, quindi il cursore non li nasconde mai.

Limiti noti:
- Le soglie sono assolute, non posizioni all'interno di ciascuna lingua. Le lingue con molte forme flesse o composte (tedesco, russo, coreano) distribuiscono la frequenza di una parola tra le sue forme, perciò le loro parole possono risultare più difficili di parole inglesi altrettanto basilari. È meglio confrontare i livelli all'interno di una stessa lingua.
- Le parole assenti dalla lista di frequenza sono di livello 10, anche quando la lista semplicemente non le contiene.
- La frequenza riflette testi generici: le parole comuni in WoW ma rare altrove vengono valutate secondo la frequenza generale.

## Licenza

MIT. Dati dei dizionari: definizioni di ECDICT (MIT); CC-CEDICT, HanDeDict e Wikizionario sono CC BY-SA, così come i moduli creati da essi. I livelli di difficoltà (e l'ordinamento della ricerca inversa inglese-cinese) derivano dai dati di wordfreq sotto CC BY-SA 4.0; vedi LICENSE. I nomi di WoW sono dati di gioco di Blizzard Entertainment. Il carattere incluso deriva da Noto Sans SC / TC / KR / JP e Noto Sans (SIL Open Font License 1.1).

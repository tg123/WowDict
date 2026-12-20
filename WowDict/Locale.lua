local _, ns = ...

-- Interface strings for every translation language. The interface language
-- follows the translation (target) language unless set separately
-- (db.uiLanguage). Chat messages stay English: chat fonts cannot render
-- every script. All WowDict text uses one bundled font covering Latin,
-- Cyrillic, Greek, IPA, Chinese, Korean and Japanese (tools/build_font.py).
local Locale = {}
ns.Locale = Locale

Locale.FONT = "Interface\\AddOns\\WowDict\\Fonts\\WowDict.ttf"
Locale.ALL = { "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW", "jaJP" }

-- Language names (keys in Locale.ALL order) in each interface language.
local NAMES = {
    enUS = { "English", "German", "Spanish (Spain)", "Spanish (Mexico)", "French", "Italian", "Korean",
             "Portuguese (Brazil)", "Russian", "Simplified Chinese", "Traditional Chinese", "Japanese" },
    deDE = { "Englisch", "Deutsch", "Spanisch (Spanien)", "Spanisch (Mexiko)", "Französisch", "Italienisch",
             "Koreanisch", "Portugiesisch (Brasilien)", "Russisch", "Vereinfachtes Chinesisch",
             "Traditionelles Chinesisch", "Japanisch" },
    esES = { "Inglés", "Alemán", "Español (España)", "Español (México)", "Francés", "Italiano", "Coreano",
             "Portugués (Brasil)", "Ruso", "Chino simplificado", "Chino tradicional", "Japonés" },
    frFR = { "Anglais", "Allemand", "Espagnol (Espagne)", "Espagnol (Mexique)", "Français", "Italien", "Coréen",
             "Portugais (Brésil)", "Russe", "Chinois simplifié", "Chinois traditionnel", "Japonais" },
    itIT = { "Inglese", "Tedesco", "Spagnolo (Spagna)", "Spagnolo (Messico)", "Francese", "Italiano", "Coreano",
             "Portoghese (Brasile)", "Russo", "Cinese semplificato", "Cinese tradizionale", "Giapponese" },
    koKR = { "영어", "독일어", "스페인어(스페인)", "스페인어(멕시코)", "프랑스어", "이탈리아어", "한국어",
             "포르투갈어(브라질)", "러시아어", "중국어(간체)", "중국어(번체)", "일본어" },
    ptBR = { "Inglês", "Alemão", "Espanhol (Espanha)", "Espanhol (México)", "Francês", "Italiano", "Coreano",
             "Português (Brasil)", "Russo", "Chinês simplificado", "Chinês tradicional", "Japonês" },
    ruRU = { "Английский", "Немецкий", "Испанский (Испания)", "Испанский (Мексика)", "Французский",
             "Итальянский", "Корейский", "Португальский (Бразилия)", "Русский", "Китайский (упрощённый)",
             "Китайский (традиционный)", "Японский" },
    zhCN = { "英语", "德语", "西班牙语（西班牙）", "西班牙语（墨西哥）", "法语", "意大利语", "韩语",
             "葡萄牙语（巴西）", "俄语", "简体中文", "繁体中文", "日语" },
    zhTW = { "英語", "德語", "西班牙語（西班牙）", "西班牙語（墨西哥）", "法語", "義大利語", "韓語",
             "葡萄牙語（巴西）", "俄語", "簡體中文", "繁體中文", "日語" },
    jaJP = { "英語", "ドイツ語", "スペイン語（スペイン）", "スペイン語（メキシコ）", "フランス語", "イタリア語",
             "韓国語", "ポルトガル語（ブラジル）", "ロシア語", "簡体字中国語", "繁体字中国語", "日本語" },
}
NAMES.esMX = NAMES.esES

-- Short language names for dictionary rows ("英 → 汉").
local SHORT_CODES = { "EN", "DE", "ES", "MX", "FR", "IT", "KO", "PT", "RU", "ZH", "TW", "JA" }
local SHORT = {
    zhCN = { "英", "德", "西", "西(墨)", "法", "意", "韩", "葡", "俄", "汉", "繁", "日" },
    zhTW = { "英", "德", "西", "西(墨)", "法", "義", "韓", "葡", "俄", "簡", "繁", "日" },
    koKR = { "영", "독", "스", "스(멕)", "프", "이", "한", "포", "러", "중(간)", "중(번)", "일" },
    jaJP = { "英", "独", "西", "西(墨)", "仏", "伊", "韓", "葡", "露", "簡", "繁", "日" },
}

local S = {}
Locale.STRINGS = S

S.enUS = {
    RELOAD_NOW = "Reload UI now",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "WoW game data",
    NOT_FOUND = "Not in dictionary", COINED = "WoW word", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "WoW term (no Japanese translation in this dictionary)",
    KINDS = { n = "NPC", i = "Item", s = "Spell", z = "Zone", f = "Faction", w = "WoW" },
    LEVEL = "Lv%d",
    OPT_SUBTITLE = "Hold the lookup key and hover a word to see its translation.",
    OPT_ENABLED = "Enable word lookup", OPT_PHONETIC = "Show pronunciation",
    OPT_PRELOAD = "Load dictionaries after login (no delay on the first lookup)",
    OPT_TOOLTIP = "Show WoW names next to tooltips", OPT_MINIMAP = "Show minimap button",
    OPT_MODIFIER = "Lookup key", MOD_NONE = "None (hover only)",
    OPT_LANGUAGE = "Translate into (reload to apply)", OPT_UI_LANGUAGE = "Interface language (reload to apply)",
    UI_SAME = "Same as translation",
    OPT_PACKS = "Dictionaries", OPT_LEVEL = "Difficulty: level %d and up", OPT_SOURCES = "Text sources",
    SOURCE_NAMES = { tooltip = "Tooltips", quest = "Quest and gossip text", chat = "Chat",
                     nameplate = "Nameplates", ui = "Other UI text", reader = "Reader window" },
    LOOKUP_TITLE = "WowDict dictionary", LOOKUP_HINT = "Type a word, or a translation to search backwards",
    NO_RESULTS = "No results",
    WORDBOOK = "Word list", REMOVE = "Remove", LOOKED_UP = "Looked up %d times",
    WORDBOOK_EMPTY = "Words you hover for a second are collected here. Click the star next to a word to mark it for learning.",
    EXPORT = "Export to Anki", EXPORT_TITLE = "Export %d words to Anki",
    EXPORT_HINT = "Press Ctrl+A then Ctrl+C, paste into a .txt file, then import it in Anki (File > Import). Starred words are exported, "
        .. "or all words when none is starred.",
    OPT_MORE_PACKS = "More languages: search \"WowDict: Any\" in the CurseForge app or on "
        .. "curseforge.com, install the pack for your language, then restart the game.",
    NO_TARGET = "No language pack installed. Install a \"WowDict: Any → <language>\" pack to turn on word lookup.",
    OPT_GAMEPAD = "Gamepad: bind \"Pin\" and \"Reader: next/previous word\" under Key Bindings > AddOns > WowDict.",
}

S.zhCN = {
    RELOAD_NOW = "立即重载界面",
    PACK_ROW = "%s → %s（%s）", WOW_DATA = "魔兽游戏数据",
    NOT_FOUND = "词典中未收录", COINED = "WoW 造词", LEARNED = "WoW 译名", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "WoW 专用词（词典未收录日语释义）",
    KINDS = { n = "NPC", i = "物品", s = "法术", z = "地区", f = "阵营", w = "WoW" },
    LEVEL = "难度%d",
    OPT_SUBTITLE = "按住取词键并把鼠标移到单词上，即可显示翻译。",
    OPT_ENABLED = "开启屏幕取词", OPT_PHONETIC = "显示音标",
    OPT_PRELOAD = "登录后预加载词典（首次取词无卡顿）",
    OPT_TOOLTIP = "在提示框旁显示魔兽名词翻译", OPT_MINIMAP = "显示小地图图标",
    OPT_MODIFIER = "取词按键", MOD_NONE = "无（悬停即取词）",
    OPT_LANGUAGE = "翻译成（重载界面后生效）", OPT_UI_LANGUAGE = "界面语言（重载界面后生效）",
    UI_SAME = "与翻译语言相同",
    OPT_PACKS = "已安装词典", OPT_LEVEL = "难度：%d 级及以上", OPT_SOURCES = "取词来源",
    SOURCE_NAMES = { tooltip = "提示框", quest = "任务与对话", chat = "聊天窗口",
                     nameplate = "姓名板", ui = "其他界面文字", reader = "阅读窗口" },
    LOOKUP_TITLE = "WowDict 查词", LOOKUP_HINT = "输入单词，或输入译文反查",
    NO_RESULTS = "没有结果",
    WORDBOOK = "生词本", REMOVE = "删除", LOOKED_UP = "查过 %d 次",
    WORDBOOK_EMPTY = "按住取词键停留约一秒的单词会自动收录到这里。点击单词旁的星标，标记要背的词。",
    EXPORT = "导出到 Anki", EXPORT_TITLE = "导出 %d 个单词到 Anki",
    EXPORT_HINT = "按 Ctrl+A 全选、Ctrl+C 复制，粘贴到 .txt 文件，再在 Anki 中导入（文件 > 导入）。只导出带星标的单词；没有星标时导出全部。",
    OPT_MORE_PACKS = "更多语言：在 CurseForge 客户端或 curseforge.com 搜索“WowDict: Any”，安装所需语言的语言包，然后重启游戏。",
    NO_TARGET = "未安装语言包。请安装“WowDict: Any → <语言>”语言包以开启取词。",
    OPT_GAMEPAD = "手柄：在 按键设置 > 插件 > WowDict 中绑定“固定文字”和“下一个/上一个单词”。",
}

S.zhTW = {
    RELOAD_NOW = "立即重新載入介面",
    PACK_ROW = "%s → %s（%s）", WOW_DATA = "魔獸遊戲資料",
    NOT_FOUND = "詞典中未收錄", COINED = "WoW 造詞", LEARNED = "WoW 譯名", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "WoW 專用詞（詞典未收錄日語釋義）",
    KINDS = { n = "NPC", i = "物品", s = "法術", z = "地區", f = "陣營", w = "WoW" },
    LEVEL = "難度%d",
    OPT_SUBTITLE = "按住取詞鍵並將滑鼠移到單字上，即可顯示翻譯。",
    OPT_ENABLED = "開啟螢幕取詞", OPT_PHONETIC = "顯示發音",
    OPT_PRELOAD = "登入後預先載入詞典（首次取詞不卡頓）",
    OPT_TOOLTIP = "在提示框旁顯示魔獸名詞翻譯", OPT_MINIMAP = "顯示小地圖圖示",
    OPT_MODIFIER = "取詞按鍵", MOD_NONE = "無（懸停即取詞）",
    OPT_LANGUAGE = "翻譯成（重新載入介面後生效）", OPT_UI_LANGUAGE = "介面語言（重新載入介面後生效）",
    UI_SAME = "與翻譯語言相同",
    OPT_PACKS = "已安裝詞典", OPT_LEVEL = "難度：%d 級以上", OPT_SOURCES = "取詞來源",
    SOURCE_NAMES = { tooltip = "提示框", quest = "任務與對話", chat = "聊天視窗",
                     nameplate = "名條", ui = "其他介面文字", reader = "閱讀視窗" },
    LOOKUP_TITLE = "WowDict 查詞", LOOKUP_HINT = "輸入單字，或輸入譯文反查",
    NO_RESULTS = "沒有結果",
    WORDBOOK = "生字本", REMOVE = "刪除", LOOKED_UP = "查過 %d 次",
    WORDBOOK_EMPTY = "按住取詞鍵停留約一秒的單字會自動收錄到這裡。點擊單字旁的星號，標記要背的字。",
    EXPORT = "匯出到 Anki", EXPORT_TITLE = "匯出 %d 個單字到 Anki",
    EXPORT_HINT = "按 Ctrl+A 全選、Ctrl+C 複製，貼到 .txt 檔案，再在 Anki 中匯入（檔案 > 匯入）。只匯出有星號的單字；沒有星號時匯出全部。",
    OPT_MORE_PACKS = "更多語言：在 CurseForge 用戶端或 curseforge.com 搜尋「WowDict: Any」，安裝所需語言的語言包，然後重新啟動遊戲。",
    NO_TARGET = "未安裝語言包。請安裝「WowDict: Any → <語言>」語言包以開啟取詞。",
    OPT_GAMEPAD = "手把：在 按鍵設定 > 插件 > WowDict 中綁定「固定文字」和「下一個/上一個單字」。",
}

S.deDE = {
    RELOAD_NOW = "Oberfläche neu laden",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "WoW-Spieldaten",
    NOT_FOUND = "Nicht im Wörterbuch", COINED = "WoW-Wort", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "WoW-Begriff (keine japanische Übersetzung im Wörterbuch)",
    KINDS = { n = "NPC", i = "Gegenstand", s = "Zauber", z = "Gebiet", f = "Fraktion", w = "WoW" },
    LEVEL = "Stufe %d",
    OPT_SUBTITLE = "Halte die Nachschlagetaste und zeige auf ein Wort, um die Übersetzung zu sehen.",
    OPT_ENABLED = "Wortsuche aktivieren", OPT_PHONETIC = "Aussprache anzeigen",
    OPT_PRELOAD = "Wörterbücher nach dem Einloggen laden (keine Verzögerung beim ersten Nachschlagen)",
    OPT_TOOLTIP = "WoW-Namen neben Tooltips anzeigen", OPT_MINIMAP = "Minimap-Symbol anzeigen",
    OPT_MODIFIER = "Nachschlagetaste", MOD_NONE = "Keine (nur Zeigen)",
    OPT_LANGUAGE = "Übersetzen in (wirkt nach Neuladen)", OPT_UI_LANGUAGE = "Sprache der Oberfläche (wirkt nach Neuladen)",
    UI_SAME = "Wie Übersetzung",
    OPT_PACKS = "Wörterbücher", OPT_LEVEL = "Schwierigkeit: ab Stufe %d", OPT_SOURCES = "Textquellen",
    SOURCE_NAMES = { tooltip = "Tooltips", quest = "Quest- und Gesprächstext", chat = "Chat",
                     nameplate = "Namensplaketten", ui = "Andere Oberflächentexte", reader = "Lesefenster" },
    LOOKUP_TITLE = "WowDict-Wörterbuch", LOOKUP_HINT = "Wort eingeben oder Übersetzung rückwärts suchen",
    NO_RESULTS = "Keine Treffer",
    WORDBOOK = "Wortliste", REMOVE = "Entfernen", LOOKED_UP = "%d-mal nachgeschlagen",
    WORDBOOK_EMPTY = "Wörter, über denen du etwa eine Sekunde verweilst, werden hier gesammelt. Klicke auf den Stern neben einem Wort, "
        .. "um es zum Lernen zu markieren.",
    EXPORT = "Nach Anki exportieren", EXPORT_TITLE = "%d Wörter nach Anki exportieren",
    EXPORT_HINT = "Strg+A und Strg+C drücken, in eine .txt-Datei einfügen und in Anki importieren (Datei > Importieren). Exportiert "
        .. "werden markierte Wörter, ohne Markierung alle.",
    OPT_MORE_PACKS = "Weitere Sprachen: Suche in der CurseForge-App oder auf curseforge.com nach „WowDict: "
        .. "Any“, installiere das Paket deiner Sprache und starte das Spiel neu.",
    NO_TARGET = "Kein Sprachpaket installiert. Installiere ein „WowDict: Any → <Sprache>“-Paket, um die Wortsuche zu aktivieren.",
    OPT_GAMEPAD = "Gamepad: \"Anheften\" und \"Lesefenster: nächstes/vorheriges Wort\" unter Tastenbelegung > AddOns > WowDict belegen.",
}

S.frFR = {
    RELOAD_NOW = "Recharger l'interface",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "données du jeu WoW",
    NOT_FOUND = "Absent du dictionnaire", COINED = "Mot de WoW", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "Terme de WoW (pas de traduction japonaise dans le dictionnaire)",
    KINDS = { n = "PNJ", i = "Objet", s = "Sort", z = "Zone", f = "Faction", w = "WoW" },
    LEVEL = "Niv. %d",
    OPT_SUBTITLE = "Maintenez la touche de recherche et survolez un mot pour voir sa traduction.",
    OPT_ENABLED = "Activer la recherche de mots", OPT_PHONETIC = "Afficher la prononciation",
    OPT_PRELOAD = "Charger les dictionnaires après la connexion (pas d'attente à la première recherche)",
    OPT_TOOLTIP = "Afficher les noms de WoW à côté des infobulles", OPT_MINIMAP = "Afficher le bouton de la minicarte",
    OPT_MODIFIER = "Touche de recherche", MOD_NONE = "Aucune (survol seul)",
    OPT_LANGUAGE = "Traduire en (après rechargement)", OPT_UI_LANGUAGE = "Langue de l'interface (après rechargement)",
    UI_SAME = "Comme la traduction",
    OPT_PACKS = "Dictionnaires", OPT_LEVEL = "Difficulté : niveau %d et plus", OPT_SOURCES = "Sources de texte",
    SOURCE_NAMES = { tooltip = "Infobulles", quest = "Quêtes et dialogues", chat = "Discussion",
                     nameplate = "Barres de nom", ui = "Autres textes de l'interface", reader = "Fenêtre de lecture" },
    LOOKUP_TITLE = "Dictionnaire WowDict", LOOKUP_HINT = "Saisissez un mot, ou une traduction pour chercher à l'envers",
    NO_RESULTS = "Aucun résultat",
    WORDBOOK = "Liste de mots", REMOVE = "Retirer", LOOKED_UP = "Recherché %d fois",
    WORDBOOK_EMPTY = "Les mots survolés pendant une seconde sont rassemblés ici. Cliquez sur l'étoile à côté d'un mot pour le marquer à "
        .. "apprendre.",
    EXPORT = "Exporter vers Anki", EXPORT_TITLE = "Exporter %d mots vers Anki",
    EXPORT_HINT = "Appuyez sur Ctrl+A puis Ctrl+C, collez dans un fichier .txt, puis importez-le dans Anki (Fichier > Importer). Les "
        .. "mots marqués d'une étoile sont exportés, ou tous s'il n'y en a aucun.",
    OPT_MORE_PACKS = "Plus de langues : cherchez « WowDict: Any » dans l'application CurseForge ou sur "
        .. "curseforge.com, installez le pack de votre langue, puis redémarrez le jeu.",
    NO_TARGET = "Aucun pack de langue installé. Installez un pack « WowDict: Any → <langue> » pour activer la recherche de mots.",
    OPT_GAMEPAD = "Manette : associez « Épingler » et « Lecture : mot suivant/précédent » dans Raccourcis > AddOns > WowDict.",
}

S.esES = {
    RELOAD_NOW = "Recargar interfaz",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "datos del juego WoW",
    NOT_FOUND = "No está en el diccionario", COINED = "Palabra de WoW", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "Término de WoW (sin traducción al japonés en el diccionario)",
    KINDS = { n = "PNJ", i = "Objeto", s = "Hechizo", z = "Zona", f = "Facción", w = "WoW" },
    LEVEL = "Niv. %d",
    OPT_SUBTITLE = "Mantén la tecla de búsqueda y pasa el ratón por una palabra para ver su traducción.",
    OPT_ENABLED = "Activar búsqueda de palabras", OPT_PHONETIC = "Mostrar pronunciación",
    OPT_PRELOAD = "Cargar los diccionarios al conectarse (sin espera en la primera búsqueda)",
    OPT_TOOLTIP = "Mostrar nombres de WoW junto a los tooltips", OPT_MINIMAP = "Mostrar botón del minimapa",
    OPT_MODIFIER = "Tecla de búsqueda", MOD_NONE = "Ninguna (solo pasar el ratón)",
    OPT_LANGUAGE = "Traducir a (al recargar)", OPT_UI_LANGUAGE = "Idioma de la interfaz (al recargar)",
    UI_SAME = "Igual que la traducción",
    OPT_PACKS = "Diccionarios", OPT_LEVEL = "Dificultad: nivel %d o más", OPT_SOURCES = "Fuentes de texto",
    SOURCE_NAMES = { tooltip = "Tooltips", quest = "Misiones y diálogos", chat = "Chat",
                     nameplate = "Placas de nombre", ui = "Otros textos de la interfaz", reader = "Ventana de lectura" },
    LOOKUP_TITLE = "Diccionario WowDict", LOOKUP_HINT = "Escribe una palabra, o una traducción para buscar al revés",
    NO_RESULTS = "Sin resultados",
    WORDBOOK = "Lista de palabras", REMOVE = "Quitar", LOOKED_UP = "Buscada %d veces",
    WORDBOOK_EMPTY = "Las palabras sobre las que te detienes un segundo se guardan aquí. Haz clic en la estrella junto a una palabra "
        .. "para marcarla para estudiar.",
    EXPORT = "Exportar a Anki", EXPORT_TITLE = "Exportar %d palabras a Anki",
    EXPORT_HINT = "Pulsa Ctrl+A y luego Ctrl+C, pega en un archivo .txt e impórtalo en Anki (Archivo > Importar). Se exportan las "
        .. "palabras con estrella, o todas si no hay ninguna.",
    OPT_MORE_PACKS = "Más idiomas: busca «WowDict: Any» en la aplicación de CurseForge o en "
        .. "curseforge.com, instala el paquete de tu idioma y reinicia el juego.",
    NO_TARGET = "No hay ningún paquete de idioma instalado. Instala un paquete «WowDict: "
        .. "Any → <idioma>» para activar la búsqueda de palabras.",
    OPT_GAMEPAD = "Mando: asigna \"Fijar\" y \"Lectura: palabra siguiente/anterior\" en Asignación de teclas > Accesorios > WowDict.",
}
S.esMX = S.esES

S.itIT = {
    RELOAD_NOW = "Ricarica l'interfaccia",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "dati di gioco WoW",
    NOT_FOUND = "Non presente nel dizionario", COINED = "Parola di WoW", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "Termine di WoW (nessuna traduzione giapponese nel dizionario)",
    KINDS = { n = "PNG", i = "Oggetto", s = "Incantesimo", z = "Zona", f = "Fazione", w = "WoW" },
    LEVEL = "Liv. %d",
    OPT_SUBTITLE = "Tieni premuto il tasto di ricerca e passa il mouse su una parola per vederne la traduzione.",
    OPT_ENABLED = "Attiva la ricerca di parole", OPT_PHONETIC = "Mostra la pronuncia",
    OPT_PRELOAD = "Carica i dizionari dopo l'accesso (nessuna attesa alla prima ricerca)",
    OPT_TOOLTIP = "Mostra i nomi di WoW accanto ai tooltip", OPT_MINIMAP = "Mostra il pulsante della minimappa",
    OPT_MODIFIER = "Tasto di ricerca", MOD_NONE = "Nessuno (solo passaggio del mouse)",
    OPT_LANGUAGE = "Traduci in (dopo il ricaricamento)", OPT_UI_LANGUAGE = "Lingua dell'interfaccia (dopo il ricaricamento)",
    UI_SAME = "Come la traduzione",
    OPT_PACKS = "Dizionari", OPT_LEVEL = "Difficoltà: livello %d e superiori", OPT_SOURCES = "Fonti di testo",
    SOURCE_NAMES = { tooltip = "Tooltip", quest = "Missioni e dialoghi", chat = "Chat",
                     nameplate = "Barre del nome", ui = "Altri testi dell'interfaccia", reader = "Finestra di lettura" },
    LOOKUP_TITLE = "Dizionario WowDict", LOOKUP_HINT = "Scrivi una parola, o una traduzione per cercare al contrario",
    NO_RESULTS = "Nessun risultato",
    WORDBOOK = "Elenco parole", REMOVE = "Rimuovi", LOOKED_UP = "Cercata %d volte",
    WORDBOOK_EMPTY = "Le parole su cui ti soffermi per un secondo vengono raccolte qui. Fai clic sulla stella accanto a una parola per "
        .. "segnarla da studiare.",
    EXPORT = "Esporta in Anki", EXPORT_TITLE = "Esporta %d parole in Anki",
    EXPORT_HINT = "Premi Ctrl+A e poi Ctrl+C, incolla in un file .txt e importalo in Anki (File > Importa). Vengono esportate le parole "
        .. "con la stella, o tutte se non ce n'è nessuna.",
    OPT_MORE_PACKS = "Altre lingue: cerca «WowDict: Any» nell'app CurseForge o su curseforge.com, "
        .. "installa il pacchetto della tua lingua e riavvia il gioco.",
    NO_TARGET = "Nessun pacchetto lingua installato. Installa un pacchetto «WowDict: Any → <lingua>» per attivare la ricerca delle parole.",
    OPT_GAMEPAD = "Controller: assegna \"Fissa\" e \"Lettura: parola successiva/precedente\" in Comandi > AddOn > WowDict.",
}

S.ptBR = {
    RELOAD_NOW = "Recarregar interface",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "dados do jogo WoW",
    NOT_FOUND = "Não está no dicionário", COINED = "Palavra de WoW", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "Termo do WoW (sem tradução para japonês no dicionário)",
    KINDS = { n = "PNJ", i = "Item", s = "Feitiço", z = "Zona", f = "Facção", w = "WoW" },
    LEVEL = "Nív. %d",
    OPT_SUBTITLE = "Segure a tecla de consulta e passe o mouse sobre uma palavra para ver a tradução.",
    OPT_ENABLED = "Ativar consulta de palavras", OPT_PHONETIC = "Mostrar pronúncia",
    OPT_PRELOAD = "Carregar os dicionários após entrar (sem espera na primeira consulta)",
    OPT_TOOLTIP = "Mostrar nomes de WoW ao lado das dicas", OPT_MINIMAP = "Mostrar botão do minimapa",
    OPT_MODIFIER = "Tecla de consulta", MOD_NONE = "Nenhuma (só passar o mouse)",
    OPT_LANGUAGE = "Traduzir para (após recarregar)", OPT_UI_LANGUAGE = "Idioma da interface (após recarregar)",
    UI_SAME = "Igual à tradução",
    OPT_PACKS = "Dicionários", OPT_LEVEL = "Dificuldade: nível %d ou mais", OPT_SOURCES = "Fontes de texto",
    SOURCE_NAMES = { tooltip = "Dicas", quest = "Missões e diálogos", chat = "Bate-papo",
                     nameplate = "Placas de nome", ui = "Outros textos da interface", reader = "Janela de leitura" },
    LOOKUP_TITLE = "Dicionário WowDict", LOOKUP_HINT = "Digite uma palavra, ou uma tradução para buscar ao contrário",
    NO_RESULTS = "Nenhum resultado",
    WORDBOOK = "Lista de palavras", REMOVE = "Remover", LOOKED_UP = "Consultada %d vezes",
    WORDBOOK_EMPTY = "As palavras em que você para o cursor por um segundo são reunidas aqui. Clique na estrela ao lado de uma palavra "
        .. "para marcá-la para estudar.",
    EXPORT = "Exportar para o Anki", EXPORT_TITLE = "Exportar %d palavras para o Anki",
    EXPORT_HINT = "Pressione Ctrl+A e depois Ctrl+C, cole em um arquivo .txt e importe-o no Anki (Arquivo > Importar). São exportadas as "
        .. "palavras com estrela, ou todas se não houver nenhuma.",
    OPT_MORE_PACKS = "Mais idiomas: procure \"WowDict: Any\" no app do CurseForge ou em "
        .. "curseforge.com, instale o pacote do seu idioma e reinicie o jogo.",
    NO_TARGET = "Nenhum pacote de idioma instalado. Instale um pacote \"WowDict: Any → <idioma>\" para ativar a consulta de palavras.",
    OPT_GAMEPAD = "Controle: atribua \"Fixar\" e \"Leitura: próxima/anterior palavra\" em Teclas de atalho > AddOns > WowDict.",
}

S.ruRU = {
    RELOAD_NOW = "Перезагрузить интерфейс",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "игровые данные WoW",
    NOT_FOUND = "Нет в словаре", COINED = "Слово WoW", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "Термин WoW (в словаре нет японского перевода)",
    KINDS = { n = "НИП", i = "Предмет", s = "Заклинание", z = "Зона", f = "Фракция", w = "WoW" },
    LEVEL = "Ур. %d",
    OPT_SUBTITLE = "Удерживайте клавишу поиска и наведите курсор на слово, чтобы увидеть перевод.",
    OPT_ENABLED = "Включить поиск слов", OPT_PHONETIC = "Показывать произношение",
    OPT_PRELOAD = "Загружать словари после входа (без задержки при первом поиске)",
    OPT_TOOLTIP = "Показывать названия WoW рядом с подсказками", OPT_MINIMAP = "Показывать кнопку у миникарты",
    OPT_MODIFIER = "Клавиша поиска", MOD_NONE = "Нет (только наведение)",
    OPT_LANGUAGE = "Переводить на (после перезагрузки)", OPT_UI_LANGUAGE = "Язык интерфейса (после перезагрузки)",
    UI_SAME = "Как язык перевода",
    OPT_PACKS = "Словари", OPT_LEVEL = "Сложность: уровень %d и выше", OPT_SOURCES = "Источники текста",
    SOURCE_NAMES = { tooltip = "Подсказки", quest = "Задания и диалоги", chat = "Чат",
                     nameplate = "Индикаторы здоровья", ui = "Прочий текст интерфейса", reader = "Окно чтения" },
    LOOKUP_TITLE = "Словарь WowDict", LOOKUP_HINT = "Введите слово или перевод для обратного поиска",
    NO_RESULTS = "Ничего не найдено",
    WORDBOOK = "Список слов", REMOVE = "Удалить", LOOKED_UP = "Найдено %d раз",
    WORDBOOK_EMPTY = "Сюда попадают слова, на которых курсор задержался примерно на секунду. Нажмите на звезду рядом со словом, чтобы "
        .. "отметить его для изучения.",
    EXPORT = "Экспорт в Anki", EXPORT_TITLE = "Экспорт %d слов в Anki",
    EXPORT_HINT = "Нажмите Ctrl+A, затем Ctrl+C, вставьте в файл .txt и импортируйте его в Anki (Файл > Импорт). Экспортируются "
        .. "отмеченные звездой слова, а если таких нет, то все.",
    OPT_MORE_PACKS = "Другие языки: найдите «WowDict: Any» в приложении CurseForge или на "
        .. "curseforge.com, установите пакет нужного языка и перезапустите игру.",
    NO_TARGET = "Языковой пакет не установлен. Установите пакет «WowDict: Any → <язык>», чтобы включить поиск слов.",
    OPT_GAMEPAD = "Геймпад: назначьте «Закрепить» и «Чтение: следующее/предыдущее слово» в Назначении клавиш > Модификации > WowDict.",
}

S.koKR = {
    RELOAD_NOW = "UI 다시 불러오기",
    PACK_ROW = "%s → %s (%s)", WOW_DATA = "WoW 게임 데이터",
    NOT_FOUND = "사전에 없음", COINED = "WoW 고유어", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "WoW 용어 (사전에 일본어 번역 없음)",
    KINDS = { n = "NPC", i = "아이템", s = "주문", z = "지역", f = "진영", w = "WoW" },
    LEVEL = "난이도 %d",
    OPT_SUBTITLE = "검색 키를 누른 채 단어에 마우스를 올리면 번역이 표시됩니다.",
    OPT_ENABLED = "단어 검색 사용", OPT_PHONETIC = "발음 표시",
    OPT_PRELOAD = "접속 후 사전 미리 불러오기 (첫 검색 지연 없음)",
    OPT_TOOLTIP = "툴팁 옆에 WoW 이름 표시", OPT_MINIMAP = "미니맵 버튼 표시",
    OPT_MODIFIER = "검색 키", MOD_NONE = "없음 (마우스만 올리기)",
    OPT_LANGUAGE = "번역 언어 (UI 다시 불러오기 후 적용)", OPT_UI_LANGUAGE = "인터페이스 언어 (UI 다시 불러오기 후 적용)",
    UI_SAME = "번역 언어와 같음",
    OPT_PACKS = "사전", OPT_LEVEL = "난이도: %d 이상", OPT_SOURCES = "텍스트 출처",
    SOURCE_NAMES = { tooltip = "툴팁", quest = "퀘스트 및 대화", chat = "대화창",
                     nameplate = "이름표", ui = "기타 인터페이스 텍스트", reader = "읽기 창" },
    LOOKUP_TITLE = "WowDict 사전", LOOKUP_HINT = "단어를 입력하거나, 번역어로 역검색",
    NO_RESULTS = "결과 없음",
    WORDBOOK = "단어장", REMOVE = "삭제", LOOKED_UP = "%d번 찾아봄",
    WORDBOOK_EMPTY = "약 1초 동안 마우스를 올려 둔 단어가 여기에 모입니다. 단어 옆의 별을 눌러 외울 단어로 표시하세요.",
    EXPORT = "Anki로 내보내기", EXPORT_TITLE = "단어 %d개를 Anki로 내보내기",
    EXPORT_HINT = "Ctrl+A, Ctrl+C를 누른 뒤 .txt 파일에 붙여 넣고 Anki에서 가져오세요(파일 > 가져오기). 별표한 단어만 내보내며, 별표가 없으면 모든 단어를 내보냅니다.",
    OPT_MORE_PACKS = "다른 언어: CurseForge 앱이나 curseforge.com에서 \"WowDict: Any\"를 검색해 원하는 언어 팩을 설치한 뒤 게임을 다시 시작하세요.",
    NO_TARGET = "설치된 언어 팩이 없습니다. 단어 조회를 켜려면 \"WowDict: Any → <언어>\" 팩을 설치하세요.",
    OPT_GAMEPAD = "게임패드: 단축키 설정 > 애드온 > WowDict에서 \"고정\"과 \"읽기: 다음/이전 단어\"를 지정하세요.",
}

S.jaJP = {
    RELOAD_NOW = "今すぐUIを再読み込み",
    PACK_ROW = "%s → %s（%s）", WOW_DATA = "WoWのゲームデータ",
    NOT_FOUND = "辞書にありません", COINED = "WoW独自の単語", LEARNED = "WoW", GLOSSARY = "WoW",
    WOW_UNTRANSLATED = "WoW用語（辞書に日本語訳なし）",
    KINDS = { n = "NPC", i = "アイテム", s = "呪文", z = "地域", f = "勢力", w = "WoW" },
    LEVEL = "難易度%d",
    OPT_SUBTITLE = "検索キーを押しながら単語にカーソルを合わせると、訳が表示されます。",
    OPT_ENABLED = "単語検索を有効にする", OPT_PHONETIC = "発音を表示",
    OPT_PRELOAD = "ログイン後に辞書を読み込む（初回検索時の待ち時間なし）",
    OPT_TOOLTIP = "ツールチップの横にWoWの名称を表示", OPT_MINIMAP = "ミニマップボタンを表示",
    OPT_MODIFIER = "検索キー", MOD_NONE = "なし（カーソルを合わせるだけ）",
    OPT_LANGUAGE = "翻訳先の言語（再読み込み後に適用）", OPT_UI_LANGUAGE = "表示言語（再読み込み後に適用）",
    UI_SAME = "翻訳先の言語と同じ",
    OPT_PACKS = "辞書", OPT_LEVEL = "難易度：レベル%d以上", OPT_SOURCES = "検索対象のテキスト",
    SOURCE_NAMES = { tooltip = "ツールチップ", quest = "クエストと会話", chat = "チャット",
                     nameplate = "ネームプレート", ui = "その他のUIテキスト", reader = "リーダーウィンドウ" },
    LOOKUP_TITLE = "WowDict 辞書", LOOKUP_HINT = "単語を入力、または訳語から逆引き",
    NO_RESULTS = "該当する単語がありません",
    WORDBOOK = "単語帳", REMOVE = "削除", LOOKED_UP = "%d回検索",
    WORDBOOK_EMPTY = "約1秒カーソルを合わせた単語がここに集まります。単語の横の星をクリックすると、覚える単語として印が付きます。",
    EXPORT = "Ankiにエクスポート", EXPORT_TITLE = "%d語をAnkiにエクスポート",
    EXPORT_HINT = "Ctrl+A、Ctrl+Cでコピーし、.txtファイルに貼り付けてからAnkiで読み込んでください（ファイル > 読み込む）。星の付いた単語を書き出します。星がない場合はすべて書き出します。",
    OPT_MORE_PACKS = "他の言語：CurseForgeアプリまたはcurseforge.comで「WowDict: Any」を検索し、"
        .. "必要な言語パックをインストールしてからゲームを再起動してください。",
    NO_TARGET = "言語パックがありません。単語検索を使うには「WowDict: Any → <言語>」をインストールしてください。",
    OPT_GAMEPAD = "ゲームパッド：「キー設定 > アドオン > WowDict」で「固定」と「リーダー：次／前の単語」を割り当ててください。",
}

local current = "enUS"

function Locale.Set(locale)
    current = S[locale] and locale or "enUS"
    ns.T = S[current]
end

function Locale.Get()
    return current
end

-- Name of a language in the current interface language.
function Locale.LanguageName(locale)
    local names = NAMES[current] or NAMES.enUS
    for i, l in ipairs(Locale.ALL) do
        if l == locale then return names[i] end
    end
    return locale
end

-- Name of a language in that language itself (Deutsch, Français, 简体中文),
-- for language pickers: readable whatever the interface language is.
function Locale.NativeName(locale)
    local names = NAMES[locale]
    if not names then return locale end
    for i, l in ipairs(Locale.ALL) do
        if l == locale then return names[i] end
    end
    return locale
end

-- Short language name for dictionary rows, in the interface language.
function Locale.ShortName(locale)
    local names = SHORT[current] or SHORT_CODES
    for i, l in ipairs(Locale.ALL) do
        if l == locale then return names[i] end
    end
    return locale
end

function Locale.FontPath()
    return Locale.FONT
end

Locale.Set("enUS")

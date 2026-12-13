local _, ns = ...

-- Interface strings for every client language. The interface language
-- follows the translation (target) language unless set separately
-- (db.uiLanguage). Chat messages stay English: chat fonts cannot render
-- every script. All WowDict text uses one bundled font covering Latin,
-- Cyrillic, Greek, IPA, Chinese and Korean (tools/build_font.py).
local Locale = {}
ns.Locale = Locale

Locale.FONT = "Interface\\AddOns\\WowDict\\Fonts\\WowDict.ttf"
Locale.ALL = { "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }

-- Language names (keys in Locale.ALL order) in each interface language.
local NAMES = {
    enUS = { "English", "German", "Spanish (Spain)", "Spanish (Mexico)", "French", "Italian", "Korean",
             "Portuguese (Brazil)", "Russian", "Simplified Chinese", "Traditional Chinese" },
    deDE = { "Englisch", "Deutsch", "Spanisch (Spanien)", "Spanisch (Mexiko)", "Französisch", "Italienisch",
             "Koreanisch", "Portugiesisch (Brasilien)", "Russisch", "Vereinfachtes Chinesisch",
             "Traditionelles Chinesisch" },
    esES = { "Inglés", "Alemán", "Español (España)", "Español (México)", "Francés", "Italiano", "Coreano",
             "Portugués (Brasil)", "Ruso", "Chino simplificado", "Chino tradicional" },
    frFR = { "Anglais", "Allemand", "Espagnol (Espagne)", "Espagnol (Mexique)", "Français", "Italien", "Coréen",
             "Portugais (Brésil)", "Russe", "Chinois simplifié", "Chinois traditionnel" },
    itIT = { "Inglese", "Tedesco", "Spagnolo (Spagna)", "Spagnolo (Messico)", "Francese", "Italiano", "Coreano",
             "Portoghese (Brasile)", "Russo", "Cinese semplificato", "Cinese tradizionale" },
    koKR = { "영어", "독일어", "스페인어(스페인)", "스페인어(멕시코)", "프랑스어", "이탈리아어", "한국어",
             "포르투갈어(브라질)", "러시아어", "중국어(간체)", "중국어(번체)" },
    ptBR = { "Inglês", "Alemão", "Espanhol (Espanha)", "Espanhol (México)", "Francês", "Italiano", "Coreano",
             "Português (Brasil)", "Russo", "Chinês simplificado", "Chinês tradicional" },
    ruRU = { "Английский", "Немецкий", "Испанский (Испания)", "Испанский (Мексика)", "Французский",
             "Итальянский", "Корейский", "Португальский (Бразилия)", "Русский", "Китайский (упрощённый)",
             "Китайский (традиционный)" },
    zhCN = { "英语", "德语", "西班牙语（西班牙）", "西班牙语（墨西哥）", "法语", "意大利语", "韩语",
             "葡萄牙语（巴西）", "俄语", "简体中文", "繁体中文" },
    zhTW = { "英語", "德語", "西班牙語（西班牙）", "西班牙語（墨西哥）", "法語", "義大利語", "韓語",
             "葡萄牙語（巴西）", "俄語", "簡體中文", "繁體中文" },
}
NAMES.esMX = NAMES.esES

local S = {}
Locale.STRINGS = S

S.enUS = {
    NOT_FOUND = "Not in dictionary", COINED = "WoW word", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "dictionary", names = "WoW names", reverse = "reverse lookup", glossary = "WoW glossary",
                   ["wow-index"] = "WoW names (source)", ["wow-names"] = "WoW names (translations)" },
    LOOKUP_TITLE = "WowDict dictionary", LOOKUP_HINT = "Type a word, or a translation to search backwards",
    NO_RESULTS = "No results",
    OPT_GAMEPAD = "Gamepad: bind \"Pin\" and \"Reader: next/previous word\" under Key Bindings > AddOns > WowDict.",
}

S.zhCN = {
    NOT_FOUND = "词典中未收录", COINED = "WoW 造词", LEARNED = "WoW 译名", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "词典", names = "魔兽名称", reverse = "反查", glossary = "魔兽术语",
                   ["wow-index"] = "魔兽名称（原文）", ["wow-names"] = "魔兽名称（译名）" },
    LOOKUP_TITLE = "WowDict 查词", LOOKUP_HINT = "输入单词，或输入译文反查",
    NO_RESULTS = "没有结果",
    OPT_GAMEPAD = "手柄：在 按键设置 > 插件 > WowDict 中绑定“固定文字”和“下一个/上一个单词”。",
}

S.zhTW = {
    NOT_FOUND = "詞典中未收錄", COINED = "WoW 造詞", LEARNED = "WoW 譯名", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "詞典", names = "魔獸名稱", reverse = "反查", glossary = "魔獸術語",
                   ["wow-index"] = "魔獸名稱（原文）", ["wow-names"] = "魔獸名稱（譯名）" },
    LOOKUP_TITLE = "WowDict 查詞", LOOKUP_HINT = "輸入單字，或輸入譯文反查",
    NO_RESULTS = "沒有結果",
    OPT_GAMEPAD = "手把：在 按鍵設定 > 插件 > WowDict 中綁定「固定文字」和「下一個/上一個單字」。",
}

S.deDE = {
    NOT_FOUND = "Nicht im Wörterbuch", COINED = "WoW-Wort", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "Wörterbuch", names = "WoW-Namen", reverse = "Rückwärtssuche", glossary = "WoW-Glossar",
                   ["wow-index"] = "WoW-Namen (Quelle)", ["wow-names"] = "WoW-Namen (Übersetzungen)" },
    LOOKUP_TITLE = "WowDict-Wörterbuch", LOOKUP_HINT = "Wort eingeben oder Übersetzung rückwärts suchen",
    NO_RESULTS = "Keine Treffer",
    OPT_GAMEPAD = "Gamepad: \"Anheften\" und \"Lesefenster: nächstes/vorheriges Wort\" unter Tastenbelegung > AddOns > WowDict belegen.",
}

S.frFR = {
    NOT_FOUND = "Absent du dictionnaire", COINED = "Mot de WoW", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "dictionnaire", names = "noms de WoW", reverse = "recherche inverse", glossary = "glossaire WoW",
                   ["wow-index"] = "noms de WoW (source)", ["wow-names"] = "noms de WoW (traductions)" },
    LOOKUP_TITLE = "Dictionnaire WowDict", LOOKUP_HINT = "Saisissez un mot, ou une traduction pour chercher à l'envers",
    NO_RESULTS = "Aucun résultat",
    OPT_GAMEPAD = "Manette : associez « Épingler » et « Lecture : mot suivant/précédent » dans Raccourcis > AddOns > WowDict.",
}

S.esES = {
    NOT_FOUND = "No está en el diccionario", COINED = "Palabra de WoW", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "diccionario", names = "nombres de WoW", reverse = "búsqueda inversa", glossary = "glosario de WoW",
                   ["wow-index"] = "nombres de WoW (origen)", ["wow-names"] = "nombres de WoW (traducciones)" },
    LOOKUP_TITLE = "Diccionario WowDict", LOOKUP_HINT = "Escribe una palabra, o una traducción para buscar al revés",
    NO_RESULTS = "Sin resultados",
    OPT_GAMEPAD = "Mando: asigna \"Fijar\" y \"Lectura: palabra siguiente/anterior\" en Asignación de teclas > Accesorios > WowDict.",
}
S.esMX = S.esES

S.itIT = {
    NOT_FOUND = "Non presente nel dizionario", COINED = "Parola di WoW", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "dizionario", names = "nomi di WoW", reverse = "ricerca inversa", glossary = "glossario di WoW",
                   ["wow-index"] = "nomi di WoW (origine)", ["wow-names"] = "nomi di WoW (traduzioni)" },
    LOOKUP_TITLE = "Dizionario WowDict", LOOKUP_HINT = "Scrivi una parola, o una traduzione per cercare al contrario",
    NO_RESULTS = "Nessun risultato",
    OPT_GAMEPAD = "Controller: assegna \"Fissa\" e \"Lettura: parola successiva/precedente\" in Comandi > AddOn > WowDict.",
}

S.ptBR = {
    NOT_FOUND = "Não está no dicionário", COINED = "Palavra de WoW", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "dicionário", names = "nomes de WoW", reverse = "busca reversa", glossary = "glossário de WoW",
                   ["wow-index"] = "nomes de WoW (origem)", ["wow-names"] = "nomes de WoW (traduções)" },
    LOOKUP_TITLE = "Dicionário WowDict", LOOKUP_HINT = "Digite uma palavra, ou uma tradução para buscar ao contrário",
    NO_RESULTS = "Nenhum resultado",
    OPT_GAMEPAD = "Controle: atribua \"Fixar\" e \"Leitura: próxima/anterior palavra\" em Teclas de atalho > AddOns > WowDict.",
}

S.ruRU = {
    NOT_FOUND = "Нет в словаре", COINED = "Слово WoW", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "словарь", names = "названия WoW", reverse = "обратный поиск", glossary = "глоссарий WoW",
                   ["wow-index"] = "названия WoW (оригинал)", ["wow-names"] = "названия WoW (переводы)" },
    LOOKUP_TITLE = "Словарь WowDict", LOOKUP_HINT = "Введите слово или перевод для обратного поиска",
    NO_RESULTS = "Ничего не найдено",
    OPT_GAMEPAD = "Геймпад: назначьте «Закрепить» и «Чтение: следующее/предыдущее слово» в Назначении клавиш > Модификации > WowDict.",
}

S.koKR = {
    NOT_FOUND = "사전에 없음", COINED = "WoW 고유어", LEARNED = "WoW", GLOSSARY = "WoW",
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
    PACK_KINDS = { general = "사전", names = "WoW 이름", reverse = "역검색", glossary = "WoW 용어집",
                   ["wow-index"] = "WoW 이름 (원문)", ["wow-names"] = "WoW 이름 (번역)" },
    LOOKUP_TITLE = "WowDict 사전", LOOKUP_HINT = "단어를 입력하거나, 번역어로 역검색",
    NO_RESULTS = "결과 없음",
    OPT_GAMEPAD = "게임패드: 단축키 설정 > 애드온 > WowDict에서 \"고정\"과 \"읽기: 다음/이전 단어\"를 지정하세요.",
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

function Locale.FontPath()
    return Locale.FONT
end

Locale.Set("enUS")

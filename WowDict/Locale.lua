local _, ns = ...

-- UI strings and fonts per display (target) language. The display language
-- follows the selected dictionary target, so a German pack would bring German
-- definitions and a German UI. Chat messages stay in the client language
-- because chat fonts cannot render every script.
local Locale = {}
ns.Locale = Locale

Locale.STRINGS = {
    enUS = {
        NOT_FOUND = "Not in dictionary",
        COINED = "WoW word",
        ENGLISH = "English",
        LEARNED = "WoW",
        GLOSSARY = "WoW",
        KINDS = { n = "NPC", i = "Item", s = "Spell", z = "Zone", f = "Faction", w = "WoW" },
        PANEL_TITLE = "WowDict",
        OPT_SUBTITLE = "Hold the lookup key and hover a word to see its translation.",
        OPT_ENABLED = "Enable word lookup",
        OPT_PHONETIC = "Show phonetic transcription",
        OPT_PRELOAD = "Load dictionaries after login (no delay on the first lookup)",
        OPT_TOOLTIP = "Show WoW names next to tooltips",
        OPT_MODIFIER = "Lookup key",
        OPT_SOURCES = "Text sources",
        OPT_LANGUAGE = "Translate into (reload to apply)",
        OPT_PACKS = "Dictionaries",
        LEVEL = "Lv%d",
        OPT_LEVEL = "Difficulty: level %d and up",
        OPT_MINIMAP = "Show minimap button",
        LOOKUP_TITLE = "WowDict dictionary",
        LOOKUP_HINT = "Type a word (or a translation to search backwards)",
        NO_RESULTS = "No results",
        PACK_KINDS = { general = "General dictionary", names = "WoW names and words", reverse = "Reverse lookup" },
        SETTINGS = "Settings",
        MOD_NONE = "None (hover only)",
        SOURCE_NAMES = {
            tooltip = "Tooltips", quest = "Quest and gossip text", chat = "Chat",
            nameplate = "Nameplates", ui = "Other UI text", reader = "Reader window",
        },
        OPT_GAMEPAD = "Gamepad: bind \"Pin\" and \"Reader: next/previous word\" under Key Bindings > AddOns > WowDict.",
    },
    zhCN = {
        NOT_FOUND = "词典中未收录",
        COINED = "WoW 造词",
        ENGLISH = "英语",
        LEARNED = "WoW 译名",
        GLOSSARY = "WoW",
        KINDS = { n = "NPC", i = "物品", s = "法术", z = "地区", f = "阵营", w = "WoW" },
        PANEL_TITLE = "WowDict 魔兽词汇",
        OPT_SUBTITLE = "按住取词键并把鼠标移到单词上，即可显示翻译。",
        OPT_ENABLED = "开启屏幕取词",
        OPT_PHONETIC = "显示音标",
        OPT_PRELOAD = "登录后预加载词典（首次取词无卡顿）",
        OPT_TOOLTIP = "在提示框旁显示魔兽名词翻译",
        OPT_MODIFIER = "取词按键",
        OPT_SOURCES = "取词来源",
        OPT_LANGUAGE = "翻译成（重载界面后生效）",
        OPT_PACKS = "已安装词典",
        LEVEL = "难度%d",
        OPT_LEVEL = "难度：%d 级及以上",
        OPT_MINIMAP = "显示小地图图标",
        LOOKUP_TITLE = "WowDict 查词",
        LOOKUP_HINT = "输入英文单词，或输入中文反查英文",
        NO_RESULTS = "没有结果",
        PACK_KINDS = { general = "通用英语词典", names = "魔兽专有词汇", reverse = "中文反查英文" },
        SETTINGS = "设置",
        MOD_NONE = "无（悬停即取词）",
        SOURCE_NAMES = {
            tooltip = "提示框", quest = "任务与对话", chat = "聊天窗口",
            nameplate = "姓名板", ui = "其他界面文字", reader = "阅读窗口",
        },
        OPT_GAMEPAD = "手柄：在 按键设置 > 插件 > WowDict 中绑定“固定文字”和“下一个/上一个单词”。",
    },
}

-- Language names, in each display language.
Locale.LANGUAGES = {
    enUS = { enUS = "English", zhCN = "Simplified Chinese", zhTW = "Traditional Chinese", deDE = "German",
             frFR = "French", esES = "Spanish", ruRU = "Russian", koKR = "Korean" },
    zhCN = { enUS = "英语", zhCN = "简体中文", zhTW = "繁体中文", deDE = "德语",
             frFR = "法语", esES = "西班牙语", ruRU = "俄语", koKR = "韩语" },
}

-- Fonts for display languages the client fonts may not cover.
Locale.FONTS = {
    zhCN = "Interface\\AddOns\\WowDict\\Fonts\\WowDict.ttf",
}

local current = "enUS"

function Locale.Set(locale)
    current = Locale.STRINGS[locale] and locale or "enUS"
    ns.T = Locale.STRINGS[current]
end

function Locale.Get()
    return current
end

function Locale.LanguageName(locale)
    local names = Locale.LANGUAGES[current] or Locale.LANGUAGES.enUS
    return names[locale] or locale
end

function Locale.FontPath(locale)
    return Locale.FONTS[locale or current]
end

Locale.Set("enUS")

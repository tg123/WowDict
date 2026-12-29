local T = ...
local ns, Stub = T.ns, T.Stub

local function fixture()
    T.fixture({ wo = "wolf\twʊlf\tn. 狼\n", pe = "pelt\tpelt\tn. 毛皮\n" })
    ns.ResetDict()
end

local function questText(text)
    local f = Stub.Place(Stub.New("Frame", "QuestCoreTest", UIParent), 0, 800, 400, 100)
    local fs = f:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText(text)
    Stub.Place(fs, 0, 800, 400, 20)
    return f
end

T.test("core: no globals beyond what WoW requires", function()
    T.eq(table.concat(Stub.addonGlobals, " "),
        "BINDING_HEADER_WOWDICT BINDING_NAME_WOWDICT_CARDS BINDING_NAME_WOWDICT_LOOKUP BINDING_NAME_WOWDICT_NEXT BINDING_NAME_WOWDICT_PIN "
        .. "BINDING_NAME_WOWDICT_PREV BINDING_NAME_WOWDICT_QUIZ BINDING_NAME_WOWDICT_TOGGLE SLASH_WOWDICT1 SLASH_WOWDICT2 WowDictDB")
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" })
    local before = {}
    for k in pairs(_G) do before[k] = true end
    ns.Lookup.Open("wolf")
    ns.UI.ShowReader("wolf")
    ns.UI.ShowPopup("x")
    ns.UI.ShowHighlight({ left = 0, right = 1, top = 1, bottom = 0 })
    ns.Options.Register()
    ns.Options.Panel():Show()
    _G.Minimap = Stub.Place(Stub.New("Frame", nil, UIParent), 1800, 1000, 140, 140)
    ns.MinimapButton.SetShown(true)
    _G.Minimap = nil
    local created = {}
    for k in pairs(_G) do
        if not before[k] then created[#created + 1] = k end
    end
    T.eq(table.concat(created, " "), "", "UI creates no globals")
    ns.Lookup.Toggle()
    ns.UI.HideReader()
    ns.UI.Hide()
end)

T.test("core: Esc closes windows; key bindings arrive through EventRegistry", function()
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" })
    EventRegistry:TriggerEvent("WowDict.Binding", "LOOKUP")
    T.ok(ns.Lookup.IsShown(), "binding opens the dictionary")
    local f = ns.Lookup.Frame()
    f:GetScript("OnKeyDown")(f, "W")
    T.ok(f:IsShown(), "other keys pass through")
    f:GetScript("OnKeyDown")(f, "ESCAPE")
    T.ok(not f:IsShown(), "Esc closes")
end)

T.test("core: saved variables get defaults", function()
    T.eq(WowDictDB, ns.db)
    T.eq(ns.db.modifier, "ALT")
    T.eq(ns.db.sources.chat, true)
    local merged = ns.CopyDefaults({ modifier = "CTRL", sources = { chat = false } }, ns.DEFAULTS)
    T.eq(merged.modifier, "CTRL")
    T.eq(merged.sources.chat, false)
    T.eq(merged.sources.quest, true)
end)

T.test("core: hover with the modifier shows the definition", function()
    fixture()
    local f = questText("Bring me wolves")
    Stub.foci = { f }
    Stub.cursor = { 70, 795 } -- "wolves" spans x 45..75
    Stub.keys.ALT = false
    Stub.Tick(1)
    T.ok(not ns.UI.IsPopupShown(), "no popup without modifier")
    Stub.keys.ALT = true
    Stub.Tick(1)
    T.ok(ns.UI.IsPopupShown(), "popup shown")
    local text = ns.UI.Popup().text:GetText()
    T.contains(text, "wolves")
    T.contains(text, "→ wolf")
    T.contains(text, "n. 狼")
    T.ok(ns.UI.Highlight():IsShown())
    -- The window moves while the cursor stays on the same word: re-anchor.
    local before = ns.UI.Highlight()._point[5]
    Stub.Place(f, 0, 810, 400, 100)
    Stub.Place(f:GetRegions(), 0, 810, 400, 20)
    Stub.cursor = { 70, 805 }
    Stub.Tick(1)
    T.eq(ns.UI.Highlight()._point[5], before + 10, "highlight follows the text")
    Stub.keys.ALT = false
    Stub.Tick(1)
    T.ok(not ns.UI.IsPopupShown(), "hidden after releasing modifier")
    f:Hide()
end)

T.test("core: modifier setting and disabled state", function()
    fixture()
    local f = questText("wolf")
    Stub.foci = { f }
    Stub.cursor = { 5, 795 }
    ns.db.modifier = "NONE"
    Stub.Tick(1)
    T.ok(ns.UI.IsPopupShown(), "hover-only mode")
    ns.SetEnabled(false)
    Stub.Tick(1)
    T.ok(not ns.UI.IsPopupShown(), "disabled")
    ns.SetEnabled(true)
    ns.db.modifier = "ALT"
    f:Hide()
end)

T.test("core: unknown words still answer with not found", function()
    fixture()
    local text = ns.DescribeHit({ tokens = ns.Hit.Tokenize("Zzqx"), index = 1, line = "Zzqx", source = "quest" }, ns.db)
    T.contains(text, "Zzqx")
    T.contains(text, ns.T.NOT_FOUND)
end)

T.test("core: popup uses the bundled font", function()
    local fs = UIParent:CreateFontString()
    ns.UI.ApplyFont(fs)
    T.eq((fs:GetFont()), "Interface\\AddOns\\WowDict\\Fonts\\WowDict.ttf")
end)

T.test("core: OnFontReady waits for the bundled font and gives up in the end", function()
    -- A fresh copy: the shared one may have its font already.
    local function load()
        local copy = { Locale = ns.Locale, Hit = ns.Hit, Dict = ns.Dict }
        assert(loadfile(T.root .. "/WowDict/UI.lua"))("WowDict", copy)
        local calls = {}
        copy.UI.OnFontReady(function(loaded) calls[#calls + 1] = loaded end)
        local probe = Stub.frames[#Stub.frames]
        probe.GetStringWidth = function() return 0 end
        return copy.UI, calls, probe
    end
    local UI, calls, probe = load()
    Stub.Tick(1)
    T.eq(#calls, 0, "still loading")
    probe.GetStringWidth = function() return 13 end
    Stub.Tick(1)
    Stub.Tick(1)
    T.eq(#calls, 1, "called once")
    T.eq(calls[1], true)
    local late
    UI.OnFontReady(function(loaded) late = loaded end)
    T.eq(late, true, "at once when loaded")
    calls = select(2, load())
    Stub.Tick(31)
    T.eq(calls[1], false, "never loaded")
end)

T.test("core: difficulty is set per dictionary; packs without levels are unaffected", function()
    T.fixture({ th = "the\t1\tðə\tart. 那\n", sl = "slay\t6\t\tv. 杀\n" },
        { ni = "nightsaber\t夜刃豹\tn\tw\n" })
    ns.ResetDict()
    local function describe(text)
        return ns.DescribeHit({ tokens = ns.Hit.Tokenize(text), index = 1, line = text, source = "quest" }, ns.db)
    end
    ns.SetPackLevel("T_general", 1)
    T.contains(describe("the"), "art. 那")
    T.contains(describe("the"), ns.T.LEVEL:format(1))
    ns.SetPackLevel("T_general", 5)
    T.eq(describe("the"), nil, "level 1 word hidden")
    T.contains(describe("slay"), "v. 杀")
    ns.SetPackLevel("T_general", 10)
    T.eq(describe("slay"), nil)
    T.contains(describe("Nightsaber"), "夜刃豹", "names pack has no levels")
    T.contains(describe("Zzqx"), ns.T.NOT_FOUND, "unknown words still answer")
    T.eq(ns.SetPackLevel("T_general", 99), 10)
    ns.SetPackLevel("T_general", 1)
    T.eq(ns.db.packLevels.T_general, nil, "level 1 is the default")
end)

T.test("core: reader stepping skips words below the difficulty", function()
    T.fixture({ th = "the\t1\tðə\tart. 那\n", sl = "slay\t6\t\tv. 杀\n" })
    ns.ResetDict()
    ns.SetPackLevel("T_general", 5)
    ns.UI.ShowReader("the slay the")
    ns.UI.StepReader(1, ns.db)
    T.contains(ns.UI.Popup().text:GetText(), "v. 杀", "first word skipped")
    ns.UI.StepReader(1, ns.db)
    T.contains(ns.UI.Popup().text:GetText(), "v. 杀", "wraps past the easy words")
    ns.UI.HideReader()
    ns.SetPackLevel("T_general", 1)
end)

T.test("core: dictionaries can be turned off", function()
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" }, { ni = "nightsaber\t夜刃豹\tn\tw\n" })
    ns.ResetDict()
    ns.EnsureDict()
    T.eq(ns.Dict.Get("nightsaber").official, "夜刃豹")
    ns.SetPackEnabled("T_names", false)
    T.eq(ns.Dict.Get("nightsaber"), nil, "names pack off")
    T.eq(ns.Dict.Get("wolf").defs[1], "n. 狼", "general pack still on")
    ns.SetPackEnabled("T_names", true)
    T.eq(ns.Dict.Get("nightsaber").official, "夜刃豹")
    T.eq(ns.db.disabledPacks.T_names, nil)
end)

T.test("core: the settings page is built when first shown, not while the game loads", function()
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" })
    ns.Options.Register()
    local panel = ns.Options.Panel()
    T.ok(not panel:IsShown())
    T.eq(panel.content, nil, "nothing built before the font is ready")
    panel:Show()
    local content = T.ok(panel.content, "built on first show")
    panel:Hide()
    panel:Show()
    T.eq(panel.content, content, "built once")
end)

T.test("core: settings build with dropdowns and per-dictionary sliders", function()
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" })
    local before = #Stub.frames
    ns.Options.Register()
    ns.Options.Panel():Show()
    local sliders, bars = 0, {}
    for i = before + 1, #Stub.frames do
        if Stub.frames[i].bar then bars[Stub.frames[i].bar] = true end
    end
    for i = before + 1, #Stub.frames do
        if Stub.frames[i]._type == "Slider" and not bars[Stub.frames[i]] then sliders = sliders + 1 end
    end
    T.eq(sliders, 4, "one for the pack with levels, three for the flashcard times")
    local feedback
    for i = before + 1, #Stub.frames do
        local t = Stub.frames[i]._text
        if type(t) == "string" and t:find("farmer1992@gmail.com", 1, true) then feedback = t end
    end
    T.eq(feedback, ns.T.FEEDBACK .. "  farmer1992@gmail.com")
    -- Changing a language offers a reload button.
    local reload
    for i = before + 1, #Stub.frames do
        local f = Stub.frames[i]
        if f._type == "Button" and f._scripts.OnClick and not f:IsShown() and f._w == 160 then reload = f end
    end
    T.ok(reload, "reload button exists, hidden until a change")
end)

T.test("core: settings open on WowDict's page; own window on the gamepad UI and in combat", function()
    local opened, expanded
    Settings = {
        RegisterCanvasLayoutCategory = function(panel) return { panel = panel, ID = 7 } end,
        RegisterAddOnCategory = function() end,
    }
    local entry = { SetExpanded = function(_, v) expanded = v end }
    _G.SettingsPanel = {
        Open = function() end,
        GetCategoryList = function() return { GetCategory = function(_, id) return id == 7 and entry or nil end } end,
        SelectCategory = function(_, e) opened = e end,
    }
    ns.Options.Register()
    ns.Options.Panel():Show()
    ns.Lookup.Open()
    ns.Lookup.Frame().settingsButton:GetScript("OnClick")()
    T.eq(opened, entry, "WowDict's category selected")
    T.ok(expanded)
    T.ok(not ns.Lookup.IsShown(), "dictionary window closes")
    opened = nil
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    ns.Options.Open()
    InputUtil = nil
    T.eq(opened, nil, "not on the gamepad UI")
    T.ok(ns.Options.Window():IsShown(), "own window there")
    local window = ns.Options.Window()
    T.eq(window:GetHeight(), 520, "compact window")
    T.ok(window.content:GetHeight() > window:GetHeight(), "the rest scrolls")
    ns.Options.Window():Hide()
    local combat = InCombatLockdown
    InCombatLockdown = function() return true end
    ns.Options.Open()
    InCombatLockdown = combat
    T.eq(opened, nil, "not in combat")
    T.ok(ns.Options.Window():IsShown())
    ns.Options.Window():Hide()
    Settings, _G.SettingsPanel = nil, nil
end)

local function textsSince(before)
    local out = {}
    for i = before + 1, #Stub.frames do
        local f = Stub.frames[i]
        if f._type == "FontString" and f._text then out[#out + 1] = f._text end
    end
    return table.concat(out, "\n")
end

T.test("core: without a language pack no language is chosen and lookup stays off", function()
    ns.Packs.Reset()
    ns.Packs.Register({ id = "T_index", kind = "wow-index", source = "enUS", target = "*", priority = 10 })
    ns.Packs.Register({ id = "T_gloss", kind = "glossary", source = "*", target = "*", priority = 5 })
    ns.ResetDict()
    T.eq(ns.TargetLanguage(), nil, "no zhCN fallback")
    T.eq(ns.UILanguage(), "enUS", "interface follows the client")
    T.eq(ns.EnsureDict(), false)
    T.contains(table.concat(Stub.chat, "\n"), "No language pack installed")
    T.eq(ns.LookupText("wolf"), nil)
    local before = #Stub.frames
    ns.Options.Register()
    ns.Options.Panel():Show()
    local texts = textsSince(before)
    T.contains(texts, ns.T.NO_TARGET, "settings explain how to get a language")
    T.contains(texts, ns.T.OPT_MORE_PACKS)

    ns.Packs.Register({ id = "T_names_de", kind = "wow-names", source = "*", target = "deDE", priority = 10 })
    T.eq(ns.TargetLanguage(), "deDE", "an installed language pack is chosen")
    ns.ResetDict()
end)

T.test("core: chat messages follow the interface language where chat can show it", function()
    local oldUI, oldSetting, oldLocale = ns.Locale.Get(), ns.db.uiLanguage, Stub.locale
    ns.db.uiLanguage = "deDE"
    ns.Locale.Set("deDE")
    T.contains(ns.ChatString("ADDED"), "Wortliste")
    ns.db.uiLanguage = "zhCN"
    ns.Locale.Set("zhCN")
    T.eq(ns.ChatString("ADDED"), ns.L.ADDED, "no CJK in chat on a Western client")
    Stub.locale = "zhCN"
    T.eq(ns.ChatString("ADDED"), ns.T.ADDED, "Chinese client")
    Stub.locale, ns.db.uiLanguage = oldLocale, oldSetting
    ns.Locale.Set(oldUI)
end)

T.test("core: Japanese translates general words and labels untranslated WoW terms", function()
    local oldUI, installed = ns.Locale.Get(), Stub.installPacks
    ns.Packs.Reset()
    ns.ResetDict()
    ns.Packs.Register({ id = "T_index", kind = "wow-index", source = "enUS", target = "*", priority = 10 })
    ns.Pack("T_index")("wo", "wolf\tn1\t\t狼\nwolves\tn2\nworgs\tn3\n")
    ns.Pack("T_index")("st", "stormwind city\tz1\n")
    ns.Pack("T_index")("mu", "murlocs\tn4\tw\n")
    ns.Packs.Register({ id = "T_gloss", kind = "glossary", source = "*", target = "*" })
    ns.AddGlossary("T_gloss", { { enUS = "pug | A pickup group" } })
    ns.Packs.Register({ id = "T_japanese", kind = "general", source = "enUS", target = "jaJP", levels = 10 })
    ns.Pack("T_japanese")("wo", "wolf\t3\twʊlf\tn. オオカミ\nwork\t1\t\tn. 仕事\nworg\t5\t\tn. ウォーグ\n")
    ns.Pack("T_japanese")("mu", "murloc\t5\t\tn. マーロック\n")
    ns.Pack("T_japanese")("em", "emerald\t7\t\tn. エメラルド\n")
    ns.Pack("T_index")("th", "the emerald dreamcatcher\ti137062\n")
    Stub.installPacks = false
    ns.ApplyLanguage()
    Stub.installPacks = installed
    T.eq(ns.SourceLanguage(), "enUS")
    T.eq(ns.TargetLanguage(), "jaJP")
    T.eq(ns.Locale.Get(), "jaJP")
    T.eq(ns.Locale.NativeName("jaJP"), "日本語")
    T.ok(ns.EnsureDict())
    local wolf = ns.Dict.LookupWord("wolves")
    T.eq(wolf.defs[1], "n. オオカミ", "a lemma with a translation wins over a marker")
    T.eq(wolf.untranslatedWow, nil)
    T.eq(ns.Dict.Get("qzxq"), nil, "unknown general words are not marked as WoW terms")
    local stormwind = ns.Dict.LookupPhrase("Stormwind City")
    T.eq(stormwind.official, nil, "no official Japanese WoW name")
    T.contains(ns.UI.FormatEntry(stormwind), ns.T.WOW_UNTRANSLATED)
    T.contains(ns.UI.FormatEntry(ns.Dict.Get("pug")), ns.T.WOW_UNTRANSLATED)
    T.eq(ns.TooltipPanel.Collect({ "Travel to Stormwind City" })[1].zh, ns.T.WOW_UNTRANSLATED)
    -- A WoW name without a Japanese translation yields to the hovered word's meaning.
    local function describe(text, index)
        return ns.DescribeHit({ tokens = ns.Hit.Tokenize(text), index = index, line = text, source = "tooltip" }, ns.db)
    end
    local emerald = describe("The Emerald Dreamcatcher", 2)
    T.contains(emerald, "n. エメラルド", "dictionary meaning wins over the untranslated WoW name")
    T.ok(not emerald:find(ns.T.WOW_UNTRANSLATED, 1, true), "no untranslated label next to a real meaning")
    T.contains(describe("The Emerald Dreamcatcher", 3), ns.T.WOW_UNTRANSLATED, "label when no word has a meaning")
    T.eq(ns.TooltipPanel.Collect({ "Wolves" })[1].zh, "n. オオカミ", "a translated WoW term keeps its definition")
    T.eq(ns.TooltipPanel.Collect({ "Wolves" })[1].key, "wolf", "a resolved title is listed under its lemma")
    T.eq(ns.TooltipPanel.Collect({ "Worgs" })[1].zh, "n. ウォーグ", "recognition survives lemma resolution")
    T.eq(#ns.TooltipPanel.Collect({ "Work" }), 0, "plain general words are not WoW terms")
    local slay = ns.TooltipPanel.Collect({ "Slay Murlocs and Worgs at work" })
    T.eq(#slay, 1, "like zhCN, only coinages are listed inside sentences, not ordinary index words")
    T.eq(slay[1].en, "Murlocs")
    T.eq(slay[1].zh, "n. マーロック", "a coined inflection keeps its flag on its translated lemma")
    T.eq(ns.TooltipPanel.Collect({ "Find a pug" })[1].zh, ns.T.WOW_UNTRANSLATED)
    T.contains(table.concat(ns.Dict.Suggest("pu"), ","), "pug", "source glossary terms are suggested")
    T.eq(#ns.Dict.ReverseSearch("pickup"), 0, "source glossary explanations are not translations")
    ns.SetPackLevel("T_japanese", 5)
    local hidden, filtered = ns.Dict.Get("wolf")
    T.eq(hidden, nil, "difficulty filtering does not mean no translation")
    T.ok(filtered)
    ns.SetPackLevel("T_japanese", 1)
    ns.Lookup.Open("オオカミ")
    T.eq(ns.Lookup.State()[1], "wolf")
    ns.Lookup.Open("狼")
    T.eq(#ns.Lookup.State(), 0, "Japanese reverse lookup does not search the source index's Chinese glosses")
    ns.Lookup.Toggle()
    ns.Packs.Reset()
    ns.ResetDict()
    ns.Dict.SetTarget("zhCN")
    ns.Locale.Set(oldUI)
end)

T.test("core: Japanese settings can re-enable the WoW index", function()
    local oldUI, oldTarget, installed = ns.Locale.Get(), ns.db.target, Stub.installPacks
    ns.Packs.Reset()
    ns.ResetDict()
    ns.Packs.Register({ id = "T_index", kind = "wow-index", source = "enUS", target = "*", priority = 10 })
    ns.Packs.Register({ id = "T_japanese", kind = "general", source = "enUS", target = "jaJP", levels = 10 })
    ns.Pack("T_japanese")("wo", "wolf\t3\t\tn. オオカミ\n")
    ns.SetPackEnabled("T_index", false)
    ns.db.target = "jaJP"
    Stub.installPacks = false
    ns.ApplyLanguage()
    Stub.installPacks = installed
    T.eq(ns.TargetLanguage(), "jaJP")
    local before = #Stub.frames
    ns.Options.Register()
    ns.Options.Panel():Show()
    local box
    for i = before + 1, #Stub.frames do
        local f = Stub.frames[i]
        if f._type == "CheckButton" and f.label and f.label._text and f.label._text:find(ns.T.WOW_DATA, 1, true) then
            box = f
        end
    end
    T.ok(box, "WoW index row is offered without a Japanese names pack")
    T.ok(not box:GetChecked())
    box:SetChecked(true)
    box._scripts.OnClick(box)
    T.ok(not ns.db.disabledPacks["T_index"], "the index can be re-enabled")
    ns.Packs.Reset()
    ns.ResetDict()
    ns.db.target = oldTarget
    ns.Dict.SetTarget("zhCN")
    ns.Locale.Set(oldUI)
end)

T.test("core: dictionary list shows only loadable dictionaries, not the glossary", function()
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" })
    ns.Packs.Register({ id = "T_gloss", kind = "glossary", source = "*", target = "*", priority = 5,
        credit = "GLOSSARY_ROW" })
    ns.Packs.Register({ id = "T_index", kind = "wow-index", source = "enUS", target = "*", priority = 10 })
    local before = #Stub.frames
    ns.Options.Register()
    ns.Options.Panel():Show()
    local texts = textsSince(before)
    T.ok(not texts:find("GLOSSARY_ROW", 1, true), "glossary is built in")
    T.ok(not texts:find(ns.T.WOW_DATA, 1, true), "WoW row needs the target's names pack")

    local info = C_AddOns.GetAddOnInfo
    C_AddOns.GetAddOnInfo = function(i) return info(i), nil, nil, false, "DISABLED" end
    ns.Packs.Reset()
    ns.Packs.Discover()
    C_AddOns.GetAddOnInfo = info
    T.eq(#ns.Packs.All(), 0, "packs disabled in the AddOns list are not offered")
end)

T.test("core: whole-line names are looked up for tooltips", function()
    fixture()
    local text = ns.DescribeHit({
        tokens = ns.Hit.Tokenize("Molten Core"), index = 2, line = "Molten Core", source = "tooltip",
    }, ns.db)
    T.contains(text, "熔火之心")
end)

T.test("core: /wd opens the dictionary window, /wd <text> looks it up", function()
    fixture()
    ns.Slash("  Pelts ")
    T.contains(select(2, ns.Lookup.State()), "毛皮", "/wd <word> looks the word up")
    ns.Lookup.Toggle()
    ns.Slash("off")
    T.eq(ns.db.enabled, true, "no subcommands: 'off' is just a word")
    ns.Lookup.Toggle()
    ns.Slash("")
    T.ok(ns.Lookup.IsShown(), "/wd opens the dictionary window")
    ns.Lookup.Toggle()
end)

T.test("core: pin tooltip text into the reader and step through words", function()
    fixture()
    local tip = Stub.New("GameTooltip", "GameTooltip", UIParent)
    tip.NumLines = function() return 1 end
    tip:CreateFontString("GameTooltipTextLeft1"):SetText("Wolf pelt")
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    ns.Pin()
    T.ok(ns.UI.IsReaderShown())
    T.contains(ns.UI.Reader().body:GetText(), "|cffffd100Wolf|r")
    T.contains(ns.UI.Popup().text:GetText(), "n. 狼")
    ns.NextWord()
    T.contains(ns.UI.Popup().text:GetText(), "n. 毛皮")
    ns.NextWord()
    T.contains(ns.UI.Popup().text:GetText(), "n. 狼", "wraps around")
    ns.PrevWord()
    T.contains(ns.UI.Popup().text:GetText(), "n. 毛皮")
    ns.Pin()
    T.ok(not ns.UI.IsReaderShown(), "pin toggles the reader off")
    InputUtil = nil
    tip:Hide()
    _G.GameTooltip = nil
end)

T.test("core: next/previous word open the reader at the first/last word", function()
    fixture()
    local tip = Stub.New("GameTooltip", "GameTooltip", UIParent)
    tip.NumLines = function() return 1 end
    tip:CreateFontString("GameTooltipTextLeft1"):SetText("Wolf pelt")
    ns.NextWord()
    T.contains(ns.UI.Popup().text:GetText(), "n. 狼")
    ns.UI.HideReader()
    ns.PrevWord()
    T.contains(ns.UI.Popup().text:GetText(), "n. 毛皮")
    ns.UI.HideReader()
    tip:Hide()
    _G.GameTooltip = nil
end)

T.test("core: gamepad focus falls back to SmartNavigation selection", function()
    local btn = Stub.New("Button", nil, UIParent)
    btn:CreateFontString():SetText("Accept quest")
    SmartNavigation = { GetSelectedButton = function() return btn end }
    local text, title = ns.Gamepad.GetPinText()
    SmartNavigation = nil
    T.eq(text, "Accept quest")
    T.eq(title, "Focus")
end)

T.test("core: hovering a word for two seconds adds it to the word list", function()
    fixture()
    ns.db.wordList = {}
    local WB = ns.Wordbook
    local f = questText("Bring me wolves")
    Stub.foci = { f }
    Stub.keys.ALT = true
    Stub.cursor = { 5, 795 } -- "Bring": not in the dictionary
    Stub.Tick(0.5)
    Stub.Tick(3)
    T.eq(WB.Count(), 0, "unknown words are not added")
    Stub.cursor = { 70, 795 } -- "wolves"
    Stub.Tick(0.5)
    Stub.Tick(1)
    T.eq(WB.Has("wolf"), false, "not before two seconds")
    local bar = ns.UI.Popup().bar
    T.ok(bar:IsShown(), "dwell bar shown")
    local partial = bar:GetWidth()
    T.ok(partial > 1 and partial < ns.UI.Popup():GetWidth() - 8, "dwell bar fills")
    Stub.Tick(1.2)
    T.ok(WB.Has("wolf"), "added under its lemma")
    T.eq(WB.Get("wolf").ctx, "Bring me wolves")
    T.contains(Stub.chat[#Stub.chat], "Added to the word list: wolf")
    T.contains(ns.UI.Popup().text:GetText(), ns.T.ADDED:format("wolf"), "popup says so")
    T.eq(bar:GetWidth(), ns.UI.Popup():GetWidth() - 8, "full bar once added")
    T.eq(WB.Get("wolf").n, 1, "first lookup counted")
    local chats = #Stub.chat
    Stub.keys.ALT = false
    Stub.Tick(1)
    Stub.keys.ALT = true
    Stub.Tick(1)
    Stub.Tick(1)
    Stub.Tick(1.2)
    T.eq(WB.Get("wolf").n, 2, "listed words count each lookup")
    Stub.Tick(5)
    T.eq(WB.Get("wolf").n, 2, "once per visit")
    T.eq(#Stub.chat, chats, "no repeat message for listed words")
    Stub.keys.ALT = false
    Stub.Tick(1)
    Stub.keys.ALT = true
    Stub.Tick(1)
    Stub.Tick(1.5)
    Stub.cursor = { 60, 795 } -- still on "wolves"
    Stub.Tick(1)
    Stub.Tick(0.5)
    T.eq(WB.Get("wolf").n, 2, "moving the mouse restarts the countdown")
    Stub.Tick(1.6)
    T.eq(WB.Get("wolf").n, 3)
    Stub.keys.ALT = false
    Stub.Tick(1)
    f:Hide()
end)

T.test("core: hovering a compound saves the original word and its split meanings", function()
    T.fixture({ oa = "oaken\t2\t\tadj. 橡木的\n", sc = "scowl\t2\t\tn. 愁容\n" })
    ns.ResetDict()
    ns.db.wordList = {}
    local f = questText("Oakenscowl lives here")
    Stub.foci = { f }
    Stub.cursor = { 5, 795 }
    Stub.keys.ALT = true
    Stub.Tick(0.5)
    Stub.Tick(1)
    T.eq(ns.Wordbook.Count(), 0, "not before two seconds")
    Stub.Tick(1.2)
    T.eq(ns.Wordbook.Count(), 1)
    T.eq(ns.Wordbook.Get("oakenscowl").ctx, "Oakenscowl lives here")
    ns.SetPackLevel("T_general", 3)
    ns.Lookup.ShowTab("book")
    local detail = select(2, ns.Lookup.State())
    T.contains(detail, "oaken + scowl")
    T.contains(detail, "scowl: n. 愁容")
    T.eq(ns.Wordbook.Export(), '"oakenscowl","oaken: adj. 橡木的; scowl: n. 愁容","Oakenscowl lives here"\n')
    ns.SetPackLevel("T_general", 1)
    ns.Lookup.ShowTab("search")
    ns.Lookup.Toggle()
    Stub.keys.ALT = false
    Stub.Tick(1)
    f:Hide()
end)

T.test("core: a word that scrolls away under a still cursor is not added", function()
    fixture()
    ns.db.wordList = {}
    local WB = ns.Wordbook
    local f = questText("Bring me wolves")
    local fs = f:GetRegions()
    Stub.foci = { f }
    Stub.keys.ALT = true
    Stub.cursor = { 70, 795 } -- "wolves"
    Stub.Tick(0.5)
    -- The text moves before the next refresh; the cursor stays put.
    fs:SetText("Bring me something else")
    Stub.Tick(2.5)
    T.eq(WB.Has("wolf"), false, "the word that left the cursor is not added")
    fs:SetText("Bring me wolves")
    Stub.Tick(0.5)
    Stub.Tick(1)
    T.eq(WB.Has("wolf"), false, "the countdown restarted")
    Stub.Tick(1.2)
    T.ok(WB.Has("wolf"))
    Stub.keys.ALT = false
    Stub.Tick(1)
    f:Hide()
end)

T.test("core: word list tab, stars, removal and export", function()
    fixture()
    ns.db.wordList = {}
    local WB = ns.Wordbook
    local function keys() return table.concat((ns.Lookup.State()), ",") end
    WB.Add("pelt", 'A "fine"\tpelt')
    ns.Lookup.Open("wolf")
    local f = ns.Lookup.Frame()
    T.eq(f.rows[1].key, "wolf")
    f.rows[1].star:GetScript("OnClick")()
    T.ok(WB.Has("wolf"), "star adds the word")
    f.tabs.book:GetScript("OnClick")()
    T.eq(keys(), "wolf,pelt", "word list, most recent first")
    WB.Add("thistle")
    T.eq(keys(), "thistle,wolf,pelt", "open word list follows new words")
    T.contains(WB.Export({ "pelt" }), '"pelt","[pelt]; n. 毛皮","A ""fine"" pelt"\n', "CSV quoting")
    f.rows[1].star:GetScript("OnClick")()
    T.eq(keys(), "wolf,pelt", "unstarring takes the word out")
    f.remove:GetScript("OnClick")()
    T.eq(keys(), "pelt", "remove drops the selected word")
    T.eq(ns.Lookup.Export().text, '"pelt","[pelt]; n. 毛皮","A ""fine"" pelt"\n')
    ns.Lookup.ExportFrame():Hide()
    ns.Lookup.ShowTab("search")
    ns.Lookup.Toggle()
end)

T.test("core: word list import restores an export", function()
    fixture()
    ns.db.wordList = {}
    local WB = ns.Wordbook
    WB.Add("molten core", "=1+1, \"quoted\"")
    WB.Add("wolves", "Bring me wolves") -- starred as typed in the search tab
    WB.Add("pelt")
    local text = WB.Export()
    local added, listed, unknown = WB.Import(text)
    T.eq(added, 0, "nothing new")
    T.eq(listed, 3)
    T.eq(#unknown, 0)
    ns.db.wordList = {}
    added = WB.Import("\239\187\191" .. text:gsub("\n", "\r\n"))
    T.eq(added, 3)
    T.eq(table.concat(WB.List(), ","), "pelt,wolf,molten core", "same order")
    T.eq(WB.Get("molten core").ctx, "=1+1, \"quoted\"", "without the formula guard")
    T.eq(WB.Get("wolf").ctx, "Bring me wolves")
    T.eq(WB.Get("pelt").ctx, nil)
    for _, ctx in ipairs({ "'=1+1", "'-quoted text", "''@x", "' +1", "- x", "'tis a wolf", "' '=1" }) do
        ns.db.wordList = {}
        WB.Add("wolf", ctx)
        text = WB.Export()
        T.ok(not text:find(',"%s*[=+@%-]'), "no formula: " .. ctx)
        ns.db.wordList = {}
        WB.Import(text)
        T.eq(WB.Get("wolf").ctx, ctx, "same sentence")
    end
end)

T.test("core: word list import reads plain lists and keeps listed words", function()
    fixture()
    ns.db.wordList = {}
    local WB = ns.Wordbook
    WB.Seen("pelt", "A fine pelt")
    WB.Answer("pelt", true)
    local added, listed, unknown = WB.Import(
        'Wolves\n\n  \nwolf,,A wolf\npelt;n.;Other, pelt\n"Molten\nCore"\tx\tIn, the; core\n"qqqq",x,y\nMurloc!')
    T.eq(added, 3)
    T.eq(listed, 1)
    T.eq(table.concat(unknown, "\n"), '"qqqq",x,y')
    T.eq(table.concat(WB.List(), ","), "wolf,molten core,murloc,pelt")
    T.eq(WB.Get("wolf").ctx, "A wolf", "repeated words are merged")
    T.eq(WB.Get("molten core").ctx, "In, the; core", "only the first separator counts")
    local w = WB.Get("pelt")
    T.eq(w.ctx, "A fine pelt")
    T.eq(w.n, 1)
    T.eq(w.b, 1)
    ns.db.wordList = {}
    added, listed, unknown = WB.Import('wolf\t\t"A ""big"" wolf"\n"pelt"\t "n."\t "A\tpelt"\n\t\t"No word"\nmurloc, "n.", "A, b"')
    T.eq(added, 3)
    T.eq(listed, 0)
    T.eq(WB.Get("wolf").ctx, 'A "big" wolf', "an empty column between tabs")
    T.eq(WB.Get("pelt").ctx, "A pelt", "spaces before a quoted field")
    T.eq(WB.Get("murloc").ctx, "A, b")
    T.eq(table.concat(unknown, "\n"), '\t\t"No word"', "an empty word column")
    added, listed, unknown = WB.Import('"never closed')
    T.eq(added + listed, 0)
    T.eq(unknown[1], '"never closed')
end)

T.test("core: import window reports the result and keeps unknown lines", function()
    fixture()
    ns.db.wordList = {}
    ns.Lookup.ShowTab("book")
    local f = ns.Lookup.Frame()
    T.ok(f.import:IsShown())
    f.import:GetScript("OnClick")()
    local import = ns.Lookup.ImportFrame()
    import.box:SetText("wolf,,a || b\nqqqq || x\npelt")
    import.run:GetScript("OnClick")()
    T.eq(table.concat((ns.Lookup.State()), ","), "wolf,pelt", "the open list follows")
    T.eq(ns.Wordbook.Get("wolf").ctx, "a | b")
    T.eq(import.box:GetText(), "qqqq || x")
    T.contains(import.hint:GetText(), ns.T.IMPORT_DONE:format(2, 0))
    T.contains(import.hint:GetText(), ns.T.IMPORT_LEFT:format(1))
    import:Hide()
    ns.Lookup.ShowTab("search")
    T.ok(not f.import:IsShown())
    ns.Lookup.Toggle()
end)

T.test("core: word list translates words hidden by difficulty", function()
    T.fixture({ wo = "wolf\t1\twʊlf\tn. 狼\n" })
    ns.ResetDict()
    ns.SetPackLevel("T_general", 2)
    T.eq(ns.Dict.Get("wolf"), nil, "hidden from hover lookups")
    T.eq(ns.Wordbook.Translation("wolf"), "[wʊlf]; n. 狼")
    T.eq(ns.Wordbook.Translation("murloc"), "鱼人", "WoW translations without an official name")
    T.eq(ns.Dict.Get("wolf"), nil, "the filter still applies afterwards")
    ns.SetPackLevel("T_general", 1)
end)
T.test("core: scroll bar hides when content fits; thumb follows size and position", function()
    local parent = CreateFrame("Frame", nil, UIParent)
    local child = CreateFrame("Frame", nil, parent)
    child:SetSize(100, 1000)
    local s = ns.UI.ScrollArea(parent, child)
    s:SetSize(100, 400)
    local track = s.thumb:GetParent()
    track:SetHeight(400)
    s.Sync()
    T.ok(s.bar:IsShown(), "shown when content is taller")
    T.eq(s.thumb:GetHeight(), 160, "thumb shows the visible share")
    s.ScrollTo(600)
    T.eq(s:GetVerticalScroll(), 600)
    T.eq(s.thumb._point[5], -240, "thumb at the bottom")
    s.ScrollTo(5000)
    T.eq(s:GetVerticalScroll(), 600, "clamped")
    s:GetScript("OnMouseWheel")(s, 1)
    T.eq(s:GetVerticalScroll(), 560, "wheel scrolls up")
    child:SetHeight(300)
    s.Sync()
    T.ok(not s.bar:IsShown(), "hidden when everything fits")
    T.eq(s:GetVerticalScroll(), 0)
end)
T.test("core: a name found only as a whole line is added to the word list", function()
    T.fixture({ sh = "shrine of the seven stars\t\tn. 七星殿\n" })
    ns.ResetDict()
    ns.db.wordList = {}
    local f = questText("Shrine of the Seven Stars")
    Stub.foci = { f }
    Stub.keys.ALT = true
    Stub.cursor = { 5, 795 } -- "Shrine"
    Stub.Tick(0.5)
    Stub.Tick(2.5)
    T.ok(ns.Wordbook.Has("shrine of the seven stars"), "whole-line name added")
    Stub.keys.ALT = false
    Stub.Tick(1)
    f:Hide()
end)

T.test("core: the word list keeps the whole sentence of wrapped text", function()
    fixture()
    ns.db.wordList = {}
    local f = Stub.Place(Stub.New("Frame", "QuestWrapTest", UIParent), 0, 800, 100, 100)
    local fs = f:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetWordWrap(true)
    fs:SetText("Go now. The grey wolves hunt at night. Be careful!")
    Stub.Place(fs, 0, 800, 100, 60)
    Stub.foci = { f }
    Stub.keys.ALT = true
    Stub.cursor = { 10, 785 } -- "wolves", first word of the second row
    Stub.Tick(0.5)
    Stub.Tick(2.5)
    T.ok(ns.Wordbook.Has("wolf"))
    T.eq(ns.Wordbook.Get("wolf").ctx, "The grey wolves hunt at night.")
    Stub.keys.ALT = false
    Stub.Tick(1)
    f:Hide()
end)
T.test("core: the word list saves the sentence around the word when it is added", function()
    fixture()
    ns.db.wordList = {}
    local f = Stub.Place(Stub.New("Frame", "QuestWrapTest", UIParent), 0, 800, 100, 100)
    local fs = f:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetWordWrap(true)
    fs:SetText("Go now. The grey wolves hunt at night. Be careful!")
    Stub.Place(fs, 0, 800, 100, 60)
    Stub.foci = { f }
    Stub.keys.ALT = true
    Stub.cursor = { 10, 785 } -- "wolves", first word of the second row
    Stub.Tick(0.5)
    -- Only the row above changes; the hovered row stays the same.
    fs:SetText("Go now, the grey wolves hunt at night. Be careful!")
    Stub.Tick(2.5)
    T.ok(ns.Wordbook.Has("wolf"))
    T.eq(ns.Wordbook.Get("wolf").ctx, "Go now, the grey wolves hunt at night.")
    Stub.keys.ALT = false
    Stub.Tick(1)
    f:Hide()
end)
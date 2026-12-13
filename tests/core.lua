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
    local text = WowDictPopup.text:GetText()
    T.contains(text, "wolves")
    T.contains(text, "→ wolf")
    T.contains(text, "n. 狼")
    T.ok(WowDictHighlight:IsShown())
    -- The window moves while the cursor stays on the same word: re-anchor.
    local before = WowDictHighlight._point[5]
    Stub.Place(f, 0, 810, 400, 100)
    Stub.Place(f:GetRegions(), 0, 810, 400, 20)
    Stub.cursor = { 70, 805 }
    Stub.Tick(1)
    T.eq(WowDictHighlight._point[5], before + 10, "highlight follows the text")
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
    T.eq((ns.UI.GetFont():GetFont()), "Interface\\AddOns\\WowDict\\Fonts\\WowDict.ttf")
    local f = io.open(T.root .. "/WowDict/Fonts/WowDict.ttf", "rb")
    T.ok(f, "font file is shipped")
    f:close()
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
    T.contains(WowDictPopup.text:GetText(), "v. 杀", "first word skipped")
    ns.UI.StepReader(1, ns.db)
    T.contains(WowDictPopup.text:GetText(), "v. 杀", "wraps past the easy words")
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

T.test("core: settings build with dropdowns and per-dictionary sliders", function()
    T.fixture({ wo = "wolf\t3\twʊlf\tn. 狼\n" })
    local before = #Stub.frames
    ns.Options.Register()
    local sliders = 0
    for i = before + 1, #Stub.frames do
        if Stub.frames[i]._type == "Slider" then sliders = sliders + 1 end
    end
    T.eq(sliders, 1, "only the pack with levels gets a slider")
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    ns.Options.Open()
    InputUtil = nil
    T.ok(WowDictOptionsWindow and WowDictOptionsWindow:IsShown(), "gamepad window")
    WowDictOptionsWindow:Hide()
end)

T.test("core: whole-line names are looked up for tooltips", function()
    fixture()
    local text = ns.DescribeHit({
        tokens = ns.Hit.Tokenize("Molten Core"), index = 2, line = "Molten Core", source = "tooltip",
    }, ns.db)
    T.contains(text, "熔火之心")
end)

T.test("core: slash commands", function()
    fixture()
    ns.Slash("mod ctrl")
    T.eq(ns.db.modifier, "CTRL")
    ns.Slash("mod bogus")
    T.eq(ns.db.modifier, "CTRL")
    ns.Slash("mod alt")
    ns.Slash("source chat off")
    T.eq(ns.db.sources.chat, false)
    ns.Slash("source chat")
    T.eq(ns.db.sources.chat, true)
    ns.Slash("lookup pelts")
    T.contains(select(2, ns.Lookup.State()), "毛皮", "lookup opens the dictionary window")
    ns.Lookup.Toggle()
    ns.Slash("Pelts")
    T.contains(select(2, ns.Lookup.State()), "毛皮", "/wd <word> looks the word up")
    ns.Lookup.Toggle()
    ns.Slash("")
    T.ok(ns.Lookup.IsShown(), "/wd opens the dictionary window")
    ns.Lookup.Toggle()
    ns.Slash("off")
    T.eq(ns.db.enabled, false)
    ns.Slash("on")
    T.eq(ns.db.enabled, true)
end)

T.test("core: pin tooltip text into the reader and step through words", function()
    fixture()
    local tip = Stub.New("GameTooltip", "GameTooltip", UIParent)
    tip.NumLines = function() return 1 end
    tip:CreateFontString("GameTooltipTextLeft1"):SetText("Wolf pelt")
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    ns.Pin()
    T.ok(ns.UI.IsReaderShown())
    T.contains(WowDictReader.body:GetText(), "|cffffd100Wolf|r")
    T.contains(WowDictPopup.text:GetText(), "n. 狼")
    ns.NextWord()
    T.contains(WowDictPopup.text:GetText(), "n. 毛皮")
    ns.NextWord()
    T.contains(WowDictPopup.text:GetText(), "n. 狼", "wraps around")
    ns.PrevWord()
    T.contains(WowDictPopup.text:GetText(), "n. 毛皮")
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
    T.contains(WowDictPopup.text:GetText(), "n. 狼")
    ns.UI.HideReader()
    ns.PrevWord()
    T.contains(WowDictPopup.text:GetText(), "n. 毛皮")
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

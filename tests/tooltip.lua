local T = ...
local ns, Stub = T.ns, T.Stub
local Panel = ns.TooltipPanel

local GENERAL = {
    yo = "young\t1\t\tadj. 年轻的\n",
    sl = "slay\t6\t\tv. 杀\n",
    st = "strength\t2\t\tn. 力量\n",
    sk = "skills\t1\t\tn. 技能\n",
    re = "reputation\t3\t\tn. 名声\n",
}
local NAMES = {
    ni = "nightsaber\t夜刃豹\tn\tw\n",
    sh = "shadowglen\t幽影谷\tz\tw\n",
    th = "thunder bluff\t雷霆崖\tz\t\nthunderfury\t雷霆之怒\ti\tw\n",
    st = "strength\t力量\ts\t\n",
    sk = "skills\t技能\tw\t\n",
    re = "reputation\t声望\ti\t\n",
}

local function collect(lines)
    local got = {}
    for i, it in ipairs(Panel.Collect(lines)) do got[i] = it.en .. "=" .. it.zh end
    return table.concat(got, "|")
end

T.test("tooltip panel: WoW names and coined words inside lines", function()
    T.fixture(GENERAL, NAMES)
    T.eq(collect({ "Thunderfury", "Slay young Nightsabers in Shadowglen", "Travel to Thunder Bluff" }),
        "Thunderfury=雷霆之怒|Nightsabers=夜刃豹|Shadowglen=幽影谷|Thunder Bluff=雷霆崖")
    T.eq(collect({ "Gain strength and skills" }), "", "English words inside lines are left out")
end)

T.test("tooltip panel: one-word titles follow the dictionary difficulty", function()
    T.fixture(GENERAL, NAMES)
    ns.SetPackLevel("T_general", 1)
    T.eq(collect({ "Skills" }), "Skills=技能")
    T.eq(collect({ "Reputation" }), "Reputation=声望")
    ns.SetPackLevel("T_general", 3)
    T.eq(collect({ "Skills" }), "", "level 1 word hidden")
    T.eq(collect({ "Reputation" }), "Reputation=声望", "level 3 word kept")
    T.eq(collect({ "Nightsaber" }), "Nightsaber=夜刃豹", "coined words always")
    ns.SetPackLevel("T_general", 1)
end)

T.test("tooltip panel: shown next to a visible tooltip and hidden with it", function()
    T.fixture(GENERAL, NAMES)
    ns.SetPackLevel("T_general", 5)
    local tip = Stub.Place(Stub.New("GameTooltip", "GameTooltip", UIParent), 100, 500, 200, 60)
    tip.NumLines = function() return 2 end
    tip:CreateFontString("GameTooltipTextLeft1"):SetText("|cffa335eeThunderfury|r")
    tip:CreateFontString("GameTooltipTextLeft2"):SetText("Strength")
    ns.db.tooltipPanel = true
    Panel.Update(tip)
    local p
    for _, f in ipairs(Stub.frames) do
        if f.text and f._point and f._point[2] == tip then p = f end
    end
    T.ok(p and p:IsShown(), "panel shown")
    T.contains(p.text:GetText(), "雷霆之怒")
    T.ok(not p.text:GetText():find("力量", 1, true), "easy English word left out")
    tip:Hide()
    Panel.Update(tip)
    T.ok(not p:IsShown(), "hidden with the tooltip")
    tip:Show()
    ns.db.tooltipPanel = false
    Panel.Update(tip)
    T.ok(not p:IsShown(), "disabled")
    ns.db.tooltipPanel = true
    ns.SetPackLevel("T_general", 1)
    tip:Hide()
    _G.GameTooltip = nil
end)

T.test("tooltip panel: holding the lookup key adds its terms to the word list", function()
    T.fixture(GENERAL, NAMES)
    ns.db.wordList = {}
    local tip = Stub.Place(Stub.New("GameTooltip", "GameTooltip", UIParent), 100, 500, 200, 60)
    tip.NumLines = function() return 2 end
    tip:CreateFontString("GameTooltipTextLeft1"):SetText("Thunderfury")
    tip:CreateFontString("GameTooltipTextLeft2"):SetText("Slay young Nightsabers")
    Panel.Update(tip, 5)
    T.eq(ns.Wordbook.Count(), 0, "nothing without the lookup key")
    Stub.keys.ALT = true
    Panel.Update(tip, 1)
    local p
    for _, f in ipairs(Stub.frames) do
        if f.bar and f._point and f._point[2] == tip then p = f end
    end
    T.ok(p and p.bar:IsShown(), "dwell bar shown")
    T.eq(ns.Wordbook.Count(), 0, "not before two seconds")
    Panel.Update(tip, 1.2)
    T.eq(table.concat(ns.Wordbook.List(), ","), "nightsaber,thunderfury")
    T.eq(ns.Wordbook.Get("nightsaber").ctx, "Slay young Nightsabers")
    T.contains(p.text:GetText(), ns.T.ADDED:format("Thunderfury, Nightsabers"))
    T.contains(Stub.chat[#Stub.chat], "Thunderfury, Nightsabers")
    local chats = #Stub.chat
    Panel.Update(tip, 5)
    T.eq(#Stub.chat, chats, "added once")
    Stub.keys.ALT = false
    tip:Hide()
    Panel.Update(tip)
    _G.GameTooltip = nil
end)

T.test("tooltip panel: the mouse must stay still (lookup key None too)", function()
    T.fixture(GENERAL, NAMES)
    ns.db.wordList = {}
    ns.db.modifier = "NONE"
    local tip = Stub.Place(Stub.New("GameTooltip", "GameTooltip", UIParent), 100, 500, 200, 60)
    tip.NumLines = function() return 1 end
    tip:CreateFontString("GameTooltipTextLeft1"):SetText("Thunderfury")
    Stub.cursor = { 10, 10 }
    Panel.Update(tip, 1)
    Panel.Update(tip, 1.5)
    Stub.cursor = { 20, 10 }
    Panel.Update(tip, 1)
    T.eq(ns.Wordbook.Count(), 0, "moving restarts the countdown")
    Panel.Update(tip, 1)
    Panel.Update(tip, 1.2)
    T.ok(ns.Wordbook.Has("thunderfury"), "added after two still seconds")
    ns.db.modifier = "ALT"
    tip:Hide()
    Panel.Update(tip)
    _G.GameTooltip = nil
end)

T.test("lookup window: prefix suggestions, details and reverse search", function()
    local you = "\228\189\160" -- 你
    T.fixture(GENERAL, NAMES, nil, { ["\228\189"] = you .. "\tyoung\n" .. you .. "\228\187\172\tyoung\n" })
    ns.ResetDict()
    ns.Lookup.Open("sk")
    local results, detail = ns.Lookup.State()
    T.eq(results[1], "skills")
    T.contains(detail, "技能")
    ns.Lookup.Open("nightsabers")
    results, detail = ns.Lookup.State()
    T.eq(results[1], "nightsabers", "inflected word resolves")
    T.contains(detail, "夜刃豹")
    ns.Lookup.Open("夜刃豹")
    results = ns.Lookup.State()
    T.eq(results[1], "nightsaber", "Chinese searches backwards")
    ns.Lookup.Open(you)
    results, detail = ns.Lookup.State()
    T.eq(results[1], "young", "reverse pack")
    T.contains(detail, "年轻的")
    ns.Lookup.Open("zzzz")
    results, detail = ns.Lookup.State()
    T.eq(#results, 0)
    T.contains(detail, ns.T.NO_RESULTS)
    T.ok(ns.Lookup.IsShown())
    local gear = ns.Lookup.Frame().settingsButton
    T.eq(gear:GetNormalTexture():GetAtlas(), "128-RedButton-Exit", "same art as the close button")
    T.eq(gear:GetWidth(), 24, "same size as the close button")
    ns.Lookup.Toggle()
    T.ok(not ns.Lookup.IsShown())
end)

T.test("minimap button: toggles and opens the dictionary", function()
    _G.Minimap = Stub.Place(Stub.New("Frame", "Minimap", UIParent), 1800, 1000, 140, 140)
    Minimap.GetCenter = function() return 1870, 930 end
    ns.MinimapButton.SetShown(true)
    T.ok(ns.MinimapButton.Button():IsShown())
    ns.MinimapButton.Button():GetScript("OnClick")(ns.MinimapButton.Button(), "LeftButton")
    T.ok(ns.Lookup.IsShown(), "left-click opens the dictionary")
    ns.Lookup.Toggle()
    ns.MinimapButton.SetShown(false)
    T.ok(not ns.MinimapButton.Button():IsShown())
    T.eq(ns.db.minimap.hide, true)
    ns.MinimapButton.SetShown(true)
    _G.Minimap = nil
end)

T.test("word list: removing a word keeps the selection in view", function()
    T.fixture(GENERAL, NAMES)
    ns.ResetDict()
    ns.db.wordList = {}
    for i = 1, 20 do ns.Wordbook.Add(string.format("w%02d", i)) end
    ns.Lookup.ShowTab("book")
    local f = ns.Lookup.Frame()
    f.offset = 5
    ns.Lookup.Refresh()
    f.rows[5]:GetScript("OnClick")(f.rows[5])
    local removed = f.selected
    T.eq(removed, ns.Lookup.State()[10])
    f.remove:GetScript("OnClick")()
    local results = ns.Lookup.State()
    T.eq(#results, 19)
    T.ok(not ns.Wordbook.Has(removed))
    T.eq(f.offset, 4, "offset clamped to the shorter list")
    T.eq(f.selected, results[10], "the word now at the removed position")
    local shown
    for _, row in ipairs(f.rows) do
        if row.key == f.selected and row.sel:IsShown() then shown = true end
    end
    T.ok(shown, "selection is a visible row")
    ns.db.wordList = {}
    ns.Lookup.ShowTab("search")
    ns.Lookup.Toggle()
end)

T.test("word list: filter ignores case of UTF-8 letters", function()
    ns.db.wordList = {}
    ns.Wordbook.Add("\208\191\209\128\208\184\208\178\208\181\209\130") -- привет
    ns.Wordbook.Add("\195\169t\195\169") -- été
    T.eq(table.concat(ns.Wordbook.List("\208\159\208\160\208\152"), ","), "\208\191\209\128\208\184\208\178\208\181\209\130",
        "uppercase Cyrillic")
    T.eq(table.concat(ns.Wordbook.List("\195\137T\195\137"), ","), "\195\169t\195\169", "uppercase accented Latin")
    ns.db.wordList = {}
end)
T.test("tooltip panel: adds its terms only when no known word is under the mouse", function()
    T.fixture(GENERAL, NAMES)
    ns.db.wordList = {}
    local tip = Stub.Place(Stub.New("GameTooltip", "ItemRefTooltip", UIParent), 100, 500, 200, 60)
    tip.NumLines = function() return 2 end
    local title = tip:CreateFontString("ItemRefTooltipTextLeft1")
    title:SetFont("x", 10, "")
    title:SetJustifyH("LEFT")
    title:SetJustifyV("TOP")
    title:SetText("Thunderfury zzzz")
    Stub.Place(title, 100, 500, 200, 20)
    tip:CreateFontString("ItemRefTooltipTextLeft2"):SetText("Slay young Nightsabers")
    Stub.cursor = { 105, 495 } -- on "Thunderfury"
    Stub.keys.ALT = true
    Stub.Tick(0.5)
    Stub.Tick(1)
    Stub.Tick(1.2)
    Stub.Tick(3)
    T.eq(ns.Wordbook.Get("thunderfury").n, 1, "one lookup for one visit")
    T.eq(ns.Wordbook.Count(), 1, "only the hovered word")
    Stub.cursor = { 165, 495 } -- on "zzzz": nothing to look up there
    Stub.Tick(0.5)
    T.eq(ns.HoverWord(), nil)
    Stub.Tick(1)
    T.eq(ns.Wordbook.Has("nightsaber"), false, "the countdown starts after leaving the word")
    Stub.Tick(1.2)
    T.ok(ns.Wordbook.Has("nightsaber"), "only the tooltip has a translation")
    Stub.keys.ALT = false
    tip:Hide()
    Stub.Tick(1)
    _G.ItemRefTooltip = nil
    ns.db.wordList = {}
end)
T.test("word list: adding a word keeps the selection in view", function()
    T.fixture(GENERAL, NAMES)
    ns.ResetDict()
    ns.db.wordList = {}
    for i = 1, 20 do ns.Wordbook.Add(string.format("w%02d", i)) end
    ns.Lookup.ShowTab("book")
    local f = ns.Lookup.Frame()
    f.rows[15]:GetScript("OnClick")(f.rows[15])
    local selected = f.selected
    T.eq(selected, ns.Lookup.State()[15])
    ns.Wordbook.Add("w21")
    T.eq(f.selected, selected, "selection unchanged")
    local shown
    for _, row in ipairs(f.rows) do
        if row.key == f.selected and row.sel:IsShown() then shown = true end
    end
    T.ok(shown, "selection is a visible row")
    ns.db.wordList = {}
    ns.Lookup.ShowTab("search")
    ns.Lookup.Toggle()
end)
T.test("tooltip panel: inflected titles are stored under their lemma", function()
    T.fixture({ wo = "wolves\t@wolf\nwolf\t1\t\tn. 狼\n" }, { wo = "wolves\t狼群\tw\t\n" })
    local items = Panel.Collect({ "Wolves", "Wolves" })
    T.eq(#items, 1)
    T.eq(items[1].en, "Wolves")
    T.eq(items[1].key, "wolf", "same key as the hover lookup")
end)
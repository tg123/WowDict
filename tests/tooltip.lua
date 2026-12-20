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

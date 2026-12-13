local T = ...
local ns, Stub = T.ns, T.Stub
local Panel = ns.TooltipPanel

local GENERAL = {
    yo = "young\t\tadj. 年轻的\n",
    sl = "slay\t\tv. 杀\n",
    st = "strength\t\tn. 力量\n",
}
local NAMES = {
    ni = "nightsaber\t夜刃豹\tn\tw\n",
    sh = "shadowglen\t幽影谷\tz\tw\n",
    th = "thunder bluff\t雷霆崖\tz\t\nthunderfury\t雷霆之怒\ti\tw\n",
    st = "strength\t力量\ts\t\n",
}

T.test("tooltip panel: collects WoW names and coined words only", function()
    T.fixture(GENERAL, NAMES)
    local items = Panel.Collect({
        "Thunderfury",
        "Slay young Nightsabers in Shadowglen",
        "Strength",
        "Travel to Thunder Bluff",
    })
    local got = {}
    for i, it in ipairs(items) do got[i] = it.en .. "=" .. it.zh end
    T.eq(table.concat(got, "|"),
        "Thunderfury=雷霆之怒|Nightsabers=夜刃豹|Shadowglen=幽影谷|Thunder Bluff=雷霆崖")
end)

T.test("tooltip panel: shown next to a visible tooltip and hidden with it", function()
    T.fixture(GENERAL, NAMES)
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
    T.ok(not p.text:GetText():find("力量", 1, true), "plain English words are left out")
    tip:Hide()
    Panel.Update(tip)
    T.ok(not p:IsShown(), "hidden with the tooltip")
    tip:Show()
    ns.db.tooltipPanel = false
    Panel.Update(tip)
    T.ok(not p:IsShown(), "disabled")
    ns.db.tooltipPanel = true
    tip:Hide()
    _G.GameTooltip = nil
end)

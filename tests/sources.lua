local T = ...
local Sources, Stub = T.ns.Sources, T.Stub

local function textFrame(name, parentFrame, text, l, t, w, h, kind)
    local f = Stub.Place(Stub.New(kind or "Frame", name, parentFrame or UIParent), l, t, w, h)
    local fs = f:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText(text)
    Stub.Place(fs, l, t, w, h)
    return f, fs
end

T.test("sources: classify by frame type and ancestor names", function()
    local chat = Stub.New("ScrollingMessageFrame", "ChatFrame7", UIParent)
    local inner = Stub.New("Frame", nil, chat)
    T.eq(Sources.Classify(inner), "chat")
    T.eq(Sources.Classify(Stub.New("Frame", "QuestDetailScrollChildFrame", UIParent)), "quest")
    T.eq(Sources.Classify(Stub.New("Frame", "GossipFrame", UIParent)), "quest")
    T.eq(Sources.Classify(Stub.New("GameTooltip", "SomeTooltip", UIParent)), "tooltip")
    T.eq(Sources.Classify(Stub.New("Frame", "CharacterFrame", UIParent)), "ui")
end)

T.test("sources: text in a child of the mouse focus is found", function()
    local quest = Stub.Place(Stub.New("Frame", "QuestFrameTest", UIParent), 0, 800, 400, 400)
    local _, fs = textFrame(nil, quest, "Bring me ten wolf pelts", 10, 790, 200, 40)
    T.ok(fs)
    Stub.foci = { quest }
    local hit = Sources.FindAt(60, 785, {})
    T.ok(hit, "hit")
    T.eq(hit.tokens[hit.index].text, "ten")
    T.eq(hit.source, "quest")
    T.eq(Sources.FindAt(60, 785, { quest = false }), nil, "source disabled")
end)

T.test("sources: tooltips are hit-tested by geometry", function()
    local tip = textFrame("GameTooltip", nil, "Thunderfury", 500, 500, 200, 20, "GameTooltip")
    Stub.foci = { WorldFrame }
    local hit = Sources.FindAt(510, 495, {})
    T.eq(hit.source, "tooltip")
    T.eq(hit.tokens[hit.index].text, "Thunderfury")
    tip:Hide()
    T.eq(Sources.FindAt(510, 495, {}), nil)
    _G.GameTooltip = nil
end)

T.test("sources: text is found by geometry when there is no mouse focus", function()
    local f = textFrame("CharacterFrameTest", nil, "Strength Agility", 900, 300, 200, 20)
    Stub.foci = {}
    local hit = Sources.FindAt(905, 295, {})
    T.ok(hit, "found without focus (gamepad UI)")
    T.eq(hit.tokens[hit.index].text, "Strength")
    T.eq(hit.source, "ui")
    T.eq(Sources.FindAt(905, 295, { ui = false }), nil)
    f:Hide()
end)

T.test("sources: text overflowing its frame is still found", function()
    -- Quest tracker style: the line frame is narrower than its text.
    local tracker = Stub.Place(Stub.New("Frame", "TrackerTest", UIParent), 1200, 700, 300, 100)
    local line = Stub.Place(Stub.New("Frame", nil, tracker), 1200, 690, 40, 12)
    local fs = line:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText("Young Nightsaber slain")
    Stub.Place(fs, 1200, 690, 200, 12)
    Stub.foci = { tracker }
    local hit = Sources.FindAt(1240, 685, {}) -- x 40..85 = "Nightsaber", outside the line frame
    T.ok(hit, "found")
    T.eq(hit.tokens[hit.index].text, "Nightsaber")
    Stub.foci = {}
    hit = Sources.FindAt(1240, 685, {})
    T.ok(hit, "found without focus too")
    tracker:Hide()
end)

T.test("sources: scrolled text is found inside a scroll frame", function()
    -- After scrolling, the scroll child and its frames keep their small size
    -- and sit above the visible area, while the text is under the cursor.
    local quest = Stub.Place(Stub.New("Frame", "QuestScrollTest", UIParent), 1500, 900, 400, 600)
    local scroll = Stub.Place(Stub.New("ScrollFrame", nil, quest), 1500, 600, 300, 300)
    local child = Stub.Place(Stub.New("Frame", nil, scroll), 1500, 900, 300, 100)
    local info = Stub.Place(Stub.New("Frame", nil, child), 1500, 900, 300, 100)
    local desc = Stub.Place(Stub.New("Frame", nil, info), 1500, 880, 300, 50)
    local fs = desc:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText("thin the boar and saber populations")
    Stub.Place(fs, 1500, 460, 280, 20)
    Stub.foci = { scroll }
    local hit = Sources.FindAt(1505, 455, {})
    T.ok(hit, "found after scrolling")
    T.eq(hit.tokens[hit.index].text, "thin")
    T.eq(hit.source, "quest")
    quest:Hide()
end)

T.test("sources: forbidden frames are skipped", function()
    local f = textFrame(nil, nil, "hidden words", 0, 300, 200, 20)
    f._forbidden = true
    Stub.foci = { f }
    T.eq(Sources.FindAt(5, 295, {}), nil)
end)

T.test("sources: nameplates are scanned when over the world", function()
    local plate = textFrame("NamePlate1", nil, "Hogger", 300, 600, 100, 20)
    C_NamePlate = { GetNamePlates = function() return { plate } end }
    Stub.foci = { WorldFrame }
    local hit = Sources.FindAt(305, 595, {})
    T.eq(hit.source, "nameplate")
    T.eq(hit.tokens[hit.index].text, "Hogger")
    T.eq(Sources.FindAt(305, 595, { nameplate = false }), nil)
    C_NamePlate = nil
end)

T.test("sources: a restricted nameplate does not break the geometry scan", function()
    -- Chat frames take no mouse input, so chat is found by the geometry scan,
    -- which must survive regions that raise errors when measured.
    local plate = textFrame("NamePlate1", nil, "Hogger", 300, 600, 100, 20)
    plate._restricted = true
    local chat, fs = textFrame("ChatFrame1", nil, "anyone see duskstalker", 0, 100, 300, 20,
        "ScrollingMessageFrame")
    T.ok(fs)
    Stub.foci = { WorldFrame }
    local hit = Sources.FindAt(5, 95, {})
    T.ok(hit, "chat found")
    T.eq(hit.source, "chat")
    T.eq(hit.tokens[hit.index].text, "anyone")
    plate:Hide()
    chat:Hide()
end)

T.test("sources: tooltip text joins left and right columns", function()
    local tip = Stub.New("GameTooltip", "TestTip", UIParent)
    tip.NumLines = function() return 2 end
    local l1 = tip:CreateFontString("TestTipTextLeft1"); l1:SetText("|cffa335eeSword|r")
    local r1 = tip:CreateFontString("TestTipTextRight1"); r1:SetText("Main Hand")
    local l2 = tip:CreateFontString("TestTipTextLeft2"); l2:SetText("Binds when picked up")
    T.eq(Sources.TooltipText(tip), "Sword  Main Hand\nBinds when picked up")
    T.eq(Sources.CollectText(tip), "Sword\nMain Hand\nBinds when picked up")
end)

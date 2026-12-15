-- In-game tests: /wowdicttest [filter] (or /wdt). Listed in the #@debug@
-- block of WowDict.toc, so the packager strips it from release builds and
-- players never see the command. Tests run against the real client: real
-- fonts and text layout, EventRegistry, LoadAddOn and the installed packs.
local _, ns = ...

local tests = {}
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end

local SKIP = {}
local function skip(reason) error({ [SKIP] = true, reason = reason }, 0) end
local function ok(v, msg) if not v then error(msg or "expected a true value", 2) end return v end
local function eq(actual, expected, msg)
    if actual ~= expected then
        error(("%sexpected %s, got %s"):format(msg and (msg .. ": ") or "", tostring(expected), tostring(actual)), 2)
    end
end
local function contains(s, needle, msg)
    if type(s) ~= "string" or not s:find(needle, 1, true) then
        error(("%s%q not in %q"):format(msg and (msg .. ": ") or "", needle, tostring(s)), 2)
    end
end

local log -- set per run
local function note(msg) log("      " .. tostring(msg)) end

-- A plain test frame with one FontString, at the screen centre.
local box
local function fontString(text, width, justifyH, font)
    if not box then
        box = CreateFrame("Frame", nil, UIParent)
        box:SetFrameStrata("TOOLTIP")
        box:SetSize(1, 1)
        box.fs = box:CreateFontString(nil, "OVERLAY")
    end
    box:ClearAllPoints()
    box:SetPoint("CENTER")
    box:Show()
    local fs = box.fs
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", box, "CENTER", -width / 2, 100)
    if font == "wowdict" then
        ns.UI.ApplyFont(fs, 14)
    else
        fs:SetFontObject(_G.GameFontNormal)
    end
    fs:SetWidth(width)
    fs:SetJustifyH(justifyH or "LEFT")
    fs:SetJustifyV("TOP")
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    fs:SetText(text)
    return fs
end

-- Sweeps the cursor over every line of fs and returns the words found, in order.
local function sweep(fs)
    local scale = fs:GetEffectiveScale()
    local left, top, right, bottom = fs:GetLeft(), fs:GetTop(), fs:GetRight(), fs:GetBottom()
    local words, seen = {}, {}
    for y = top - 1, bottom + 1, -2 do
        for x = left, right, 1.5 do
            local hit = ns.Hit.FromFontString(fs, x * scale, y * scale)
            if hit then
                local key = hit.y1 .. ":" .. hit.index
                if not seen[key] then
                    seen[key] = true
                    words[#words + 1] = hit.tokens[hit.index].text
                end
            end
        end
    end
    return words
end

local function tokens(text)
    local out = {}
    for _, t in ipairs(ns.Hit.Tokenize(text)) do out[#out + 1] = t.text end
    return out
end

local SAMPLE = "The brave adventurer's companions, a nightsaber and two murlocs, "
    .. "wandered through Elwynn Forest searching for well-hidden treasure chests."

-- Environment -----------------------------------------------------------------

test("no addon globals besides those WoW requires", function()
    local allowed = {
        WowDictDB = true, SLASH_WOWDICT1 = true, SLASH_WOWDICT2 = true,
        SLASH_WOWDICTTEST1 = true, SLASH_WOWDICTTEST2 = true, BINDING_HEADER_WOWDICT = true,
    }
    local extra = {}
    for k in pairs(_G) do
        if type(k) == "string" and k:upper():find("WOWDICT", 1, true) and not allowed[k]
            and not k:find("^BINDING_NAME_WOWDICT_") then
            extra[#extra + 1] = k
        end
    end
    table.sort(extra)
    eq(#extra, 0, "unexpected globals: " .. table.concat(extra, ", "))
end)

test("EventRegistry bridge is available", function()
    ok(EventRegistry and EventRegistry.TriggerEvent and EventRegistry.RegisterCallback, "EventRegistry")
end)

test("languages resolve", function()
    local s, t, ui = ns.SourceLanguage(), ns.TargetLanguage(), ns.UILanguage()
    note(("client %s, source %s, target %s, interface %s, gamepad UI %s"):format(
        GetLocale(), s, tostring(t), tostring(ui), tostring(ns.Gamepad.IsGamepadUI())))
    ok(s and t and ui)
    ok(ns.Locale.NativeName(t) ~= "", "native name")
end)

test("bundled font loads and renders Chinese", function()
    -- A fresh FontString each time, so earlier font use in the session cannot hide a failure.
    local fs = UIParent:CreateFontString(nil, "OVERLAY")
    local ret = fs:SetFont(ns.Locale.FONT, 14, "")
    local path = fs:GetFont()
    note(("SetFont returned %s; GetFont: %s"):format(tostring(ret), tostring(path)))
    fs:SetText("屏幕取词 词典")
    note(("GetFont after SetText: %s, width %.1f"):format(tostring(fs:GetFont()), fs:GetStringWidth()))
    contains(path or fs:GetFont(), "WowDict", "font path")
    ok(fs:GetStringWidth() > 40, "Chinese text has width " .. fs:GetStringWidth())
    fs:SetText("")
end)

-- Dictionaries --------------------------------------------------------------

test("dictionary packs load for the current pair", function()
    ok(ns.EnsureDict(), "no pack loaded")
    local ids = {}
    for _, p in ipairs(ns.Packs.Active()) do ids[#ids + 1] = p.id end
    note("active: " .. table.concat(ids, ", "))
    ok(#ids > 0)
end)

local SAMPLE_WORD = {
    enUS = "dragons", deDE = "Drache", frFR = "dragon", esES = "dragón", esMX = "dragón",
    itIT = "drago", ptBR = "dragão", ruRU = "дракон", koKR = "용", zhCN = "龙", zhTW = "龍",
}

local function hasKind(kind)
    for _, p in ipairs(ns.Packs.Active()) do
        if p.kind == kind then return p end
    end
end

test("general dictionary finds a common word", function()
    ns.EnsureDict()
    if not hasKind("general") then skip("no general dictionary for this pair") end
    local word = SAMPLE_WORD[ns.SourceLanguage()]
    local e = ns.Dict.LookupWord(word)
    ok(e, word .. " not found")
    note(word .. " -> " .. ns.UI.ShortText(e))
end)

test("inflected forms resolve to their base word", function()
    local p = hasKind("general")
    if ns.SourceLanguage() ~= "enUS" or not p then skip("English general dictionary only") end
    -- grew is level 1: show every word for this test, whatever the difficulty setting.
    local saved = ns.db.packLevels[p.id]
    ns.db.packLevels[p.id] = nil
    ns.Dict.ClearCache()
    local e = ns.Dict.LookupWord("grew")
    ns.db.packLevels[p.id] = saved
    ns.Dict.ClearCache()
    ok(e and #e.defs > 0, "grew has no meaning")
    note("grew -> " .. e.defs[1])
end)

test("WoW coinage tag is only on words that are not English", function()
    if ns.SourceLanguage() ~= "enUS" or not hasKind("wow-index") then skip("English index only") end
    for _, w in ipairs({ "dragons", "wolves", "murlocs" }) do
        local e = ns.Dict.Get(w)
        local coined = e and e.coined or false
        eq(coined, w == "murlocs", w)
    end
end)

test("glossary slang", function()
    if not hasKind("glossary") then skip("WowDict_Glossary not installed or disabled") end
    local probe = { enUS = "boost", deDE = "twink", zhCN = "代练", zhTW = "代練", koKR = "쩔", ruRU = "буст" }
    local word = probe[ns.SourceLanguage()] or "boost"
    local e = ns.Dict.Get(word) or ns.Dict.LookupWord(word)
    ok(e and e.wow, word .. " has no glossary entry")
    note(word .. " -> " .. e.wow)
end)

test("WoW names from game data", function()
    if not hasKind("wow-index") then skip("no WoW index pack for this source language") end
    if ns.SourceLanguage() ~= "enUS" then skip("English names only") end
    local e = ns.Dict.LookupPhrase("Elwynn Forest")
    ok(e and (e.official or e.wowWord), "Elwynn Forest")
    note("Elwynn Forest -> " .. ns.UI.ShortText(e))
end)

-- Screen word lookup ----------------------------------------------------------

test("every word of wrapped text is reachable by the cursor", function()
    for _, justify in ipairs({ "LEFT", "CENTER", "RIGHT" }) do
        local fs = fontString(SAMPLE, 220, justify)
        local found, want = sweep(fs), tokens(SAMPLE)
        eq(table.concat(found, " "), table.concat(want, " "), justify)
    end
end)

test("simulated wrapping matches the client's line count", function()
    if not fontString("", 100).GetNumLines then skip("FontString:GetNumLines missing") end
    box.measure = box.measure or box:CreateFontString(nil, "OVERLAY")
    local m = box.measure
    if m.SetWordWrap then m:SetWordWrap(false) end
    for _, width in ipairs({ 120, 180, 260, 400 }) do
        local fs = fontString(SAMPLE, width)
        local font, size, flags = fs:GetFont()
        m:SetFont(font, size, flags)
        local lines = ns.Hit.Layout(ns.Hit.StripEscapes(SAMPLE), fs:GetWidth(), function(s)
            m:SetText(s)
            return m:GetStringWidth()
        end, true)
        m:SetText("")
        eq(#lines, fs:GetNumLines(), "width " .. width)
    end
end)

test("hover rect lies on the word", function()
    local fs = fontString("Hover the word treasure here", 400)
    local scale, k = fs:GetEffectiveScale(), fs:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local word, hit
    for x = fs:GetLeft(), fs:GetRight(), 1 do
        local h = ns.Hit.FromFontString(fs, x * scale, (fs:GetTop() - 3) * scale)
        if h and h.tokens[h.index].text == "treasure" then hit, word = h, x break end
    end
    ok(hit, "treasure not hit")
    ok(hit.rect.left <= word * k + 0.5 and hit.rect.right >= word * k - 0.5, "rect contains the cursor")
    ok(hit.rect.left >= fs:GetLeft() * k - 0.5 and hit.rect.right <= fs:GetRight() * k + 0.5, "rect inside text")
end)

test("Chinese text is hit character by character", function()
    local text = "暴风城的冒险者"
    local fs = fontString(text, 300, "LEFT", "wowdict")
    local scale = fs:GetEffectiveScale()
    local left = fs:GetLeft()
    local hit = ns.Hit.FromFontString(fs, (left + 3) * scale, (fs:GetTop() - 3) * scale)
    ok(hit and hit.chars, "no CJK hit")
    eq(#hit.chars, 7, "characters")
    eq(hit.charIndex, 1, "first character under the cursor")
end)

test("hovered word is described", function()
    ns.EnsureDict()
    if ns.SourceLanguage() ~= "enUS" or not hasKind("general") then skip("English general dictionary only") end
    local fs = fontString("A dragon sleeps", 400)
    local scale = fs:GetEffectiveScale()
    local hit
    for x = fs:GetLeft(), fs:GetRight(), 1 do
        local h = ns.Hit.FromFontString(fs, x * scale, (fs:GetTop() - 3) * scale)
        if h and h.tokens[h.index].text == "dragon" then hit = h break end
    end
    ok(hit, "dragon not hit")
    hit.source = "ui"
    contains(ns.DescribeHit(hit, ns.db), "dragon")
end)

test("tooltip lines are read", function()
    GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("CENTER")
    GameTooltip:AddLine("WowDict test line")
    GameTooltip:AddDoubleLine("Left side", "Right side")
    GameTooltip:Show()
    local lines = ns.Sources.TooltipLines(GameTooltip)
    GameTooltip:Hide()
    local all = table.concat(lines, "|")
    contains(all, "WowDict test line")
    contains(all, "Right side")
end)

-- Visible FontString below frame whose text contains needle.
local function findFontString(frame, needle, depth)
    depth = depth or 0
    if depth > 6 or not frame:IsVisible() then return nil end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsVisible() then
            local t = r:GetText()
            if type(t) == "string" and not ns.Hit.IsSecret(t) and t:find(needle, 1, true) then return r end
        end
    end
    for _, c in ipairs({ frame:GetChildren() }) do
        local fs = findFontString(c, needle, depth + 1)
        if fs then return fs end
    end
    return nil
end

test("chat messages are found under the cursor", function()
    -- Chat frames take no mouse input, so this goes through the geometry
    -- scan, which must survive restricted regions such as nameplates.
    local tried = 0
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local chat = _G["ChatFrame" .. i]
        if chat and chat:IsVisible() then
            -- The bottom visible line with readable text, laid out by an earlier frame.
            -- Combat log lines are protected |K tokens: addons cannot read them.
            local fs, protected
            for _, line in ipairs(chat.visibleLines or {}) do
                local t = line:GetText()
                if line:IsVisible() and type(t) == "string" and not ns.Hit.IsSecret(t) then
                    if ns.Hit.StripEscapes(t):find("%a") then
                        fs = line
                        break
                    elseif t:find("|K") then
                        protected = true
                    end
                end
            end
            if not fs and protected then note(chat:GetName() .. ": protected text only, unreadable") end
            if fs then
                tried = tried + 1
                local name = chat:GetName()
                note(("%s: %s"):format(name, ns.Hit.StripEscapes(fs:GetText()):gsub("%c", "?")))
                -- First word on the bottom row (lines may start with an icon).
                local scale = fs:GetEffectiveScale()
                local y = fs:GetBottom() + 3
                local x
                for px = fs:GetLeft(), fs:GetRight(), 1 do
                    if ns.Hit.FromFontString(fs, px * scale, y * scale) then
                        x = px
                        break
                    end
                end
                ok(x, name .. ": no word on the line is hit")
                local hit = ns.Sources.FindAt(x * scale, y * scale, {})
                ok(hit, name .. ": nothing found over the line")
                eq(hit.fontString, fs, name .. ": found another FontString")
                eq(hit.source, "chat", name)
            end
        end
    end
    if tried == 0 then skip("no readable chat lines visible") end
end)

-- Windows and bindings ---------------------------------------------------------

test("popup and highlight show and hide", function()
    ns.UI.ShowPopup("WowDict test popup")
    ok(ns.UI.IsPopupShown(), "popup shown")
    ns.UI.ShowHighlight({ left = 100, right = 150, top = 200, bottom = 180 })
    ok(ns.UI.Highlight():IsShown(), "highlight shown")
    ns.UI.Hide()
    ok(not ns.UI.IsPopupShown(), "popup hidden")
end)

test("dictionary window searches", function()
    local wasShown = ns.Lookup.IsShown()
    ns.Lookup.Open(SAMPLE_WORD[ns.SourceLanguage()] or "dragon")
    ok(ns.Lookup.IsShown(), "window shown")
    local results, detail = ns.Lookup.State()
    note(#results .. " results; " .. tostring(detail):gsub("\n.*", ""))
    if not wasShown then ns.Lookup.Frame():Hide() end
end)

test("key bindings reach WowDict through EventRegistry", function()
    local before = ns.Lookup.IsShown()
    EventRegistry:TriggerEvent("WowDict.Binding", "LOOKUP")
    eq(ns.Lookup.IsShown(), not before, "LOOKUP toggles the window")
    EventRegistry:TriggerEvent("WowDict.Binding", "LOOKUP")
    eq(ns.Lookup.IsShown(), before, "toggled back")
end)

test("minimap button follows the setting", function()
    local b = ns.MinimapButton.Button()
    if not b then skip("minimap button not created") end
    eq(b:IsShown(), not ns.db.minimap.hide)
end)

-- Runner ----------------------------------------------------------------------

local logFrame
local function showLog(text)
    if not logFrame then
        local f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        f:SetSize(720, 520)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        ns.UI.Backdrop(f, 0.92)
        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOP", 0, -12)
        title:SetText("WowDict test log (Ctrl+A, Ctrl+C to copy)")
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 14, -34)
        scroll:SetPoint("BOTTOMRIGHT", -34, 14)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true)
        edit:SetAutoFocus(false)
        edit:SetWidth(650)
        ns.UI.ApplyFont(edit, 12)
        edit:SetScript("OnEscapePressed", function() f:Hide() end)
        scroll:SetScrollChild(edit)
        f.edit = edit
        ns.UI.CloseOnEscape(f)
        logFrame = f
    end
    logFrame.edit:SetText(text)
    logFrame:Show()
    logFrame.edit:HighlightText()
    logFrame.edit:SetFocus()
end

local function run(filter)
    if InCombatLockdown() then
        ns.Print("|cffff6060tests cannot run in combat|r")
        return
    end
    filter = (filter or ""):lower():match("^%s*(.-)%s*$")
    local lines, passed, failed, skipped, i = {}, 0, 0, 0, 0
    log = function(line)
        DEFAULT_CHAT_FRAME:AddMessage(line)
        -- Plain text for the copy window: an unbalanced escape (a half-stripped
        -- link) would hide the rest of the log.
        lines[#lines + 1] = (line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "||"):gsub("%c", "?"))
    end
    log("WowDict tests" .. (filter ~= "" and (" matching " .. filter) or "") .. " ("
        .. (select(4, GetBuildInfo()) or "?") .. ")")
    local function step()
        i = i + 1
        local t = tests[i]
        if not t then
            if box then box:Hide() end
            local summary = ("%d passed, %d failed, %d skipped"):format(passed, failed, skipped)
            log((failed == 0 and "|cff60ff60" or "|cffff6060") .. summary .. "|r")
            showLog(table.concat(lines, "\n"))
            return
        end
        if filter == "" or t.name:lower():find(filter, 1, true) then
            local good, err = xpcall(t.fn, function(e)
                if type(e) == "table" and e[SKIP] then return e end
                return tostring(e) .. "\n" .. debugstack(2, 3, 0)
            end)
            if good then
                passed = passed + 1
                log("  |cff60ff60ok|r   " .. t.name)
            elseif type(err) == "table" and err[SKIP] then
                skipped = skipped + 1
                log("  |cffffd100skip|r " .. t.name .. " (" .. err.reason .. ")")
            else
                failed = failed + 1
                log("  |cffff6060FAIL|r " .. t.name)
                for l in tostring(err):gmatch("[^\n]+") do log("        " .. l) end
            end
        end
        C_Timer.After(0, step) -- one test per frame keeps the script watchdog happy
    end
    step()
end

SLASH_WOWDICTTEST1 = "/wowdicttest"
SLASH_WOWDICTTEST2 = "/wdt"
SlashCmdList.WOWDICTTEST = run

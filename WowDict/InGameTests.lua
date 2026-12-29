-- In-game tests: /wowdicttest [filter] (or /wdt). Listed in the #@debug@
-- block of WowDict.toc, so the packager strips it from release builds and
-- players never see the command. Tests run against the real client: real
-- fonts and text layout, EventRegistry, LoadAddOn and the installed packs.
local _, ns = ...

local tests = {}
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end
-- A test that runs over several frames: fn may call wait() to yield one frame.
local function slowTest(name, fn) tests[#tests + 1] = { name = name, fn = fn, slow = true } end
local wait = coroutine.yield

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
        fs:SetFontObject(_G[font or "GameFontNormal"])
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
    -- Show every word for this test, whatever the difficulty setting.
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

-- Every installed dictionary ---------------------------------------------------

-- Common words per game language; every general pack must know one of them.
local COMMON = {
    enUS = { "dragon", "water", "fire" }, deDE = { "drache", "wasser", "feuer" },
    frFR = { "dragon", "eau", "feu" }, esES = { "dragón", "agua", "fuego" }, esMX = { "dragón", "agua", "fuego" },
    itIT = { "drago", "acqua", "fuoco" }, ptBR = { "dragão", "água", "fogo" },
    ruRU = { "дракон", "вода", "огонь" }, koKR = { "용", "물", "불" },
    zhCN = { "龙", "水", "火" }, zhTW = { "龍", "水", "火" },
}
local KINDS = { general = true, reverse = true, glossary = true, ["wow-index"] = true, ["wow-names"] = true }

local function installedPacks()
    local list = {}
    for _, p in ipairs(ns.Packs.All()) do
        if p.installed then list[#list + 1] = p end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

local function rawLine(p, key)
    local b = p.buckets[#key >= 2 and key:sub(1, 2) or key .. " "]
    if not b then return nil end
    local s, e = b:find("\n" .. key .. "\t", 1, true)
    return s and b:match("^[^\n]*", e + 1)
end

test("every installed dictionary declares its kind, languages and levels", function()
    local list, kinds, bad = installedPacks(), {}, {}
    ok(#list > 0, "no dictionary packs installed")
    for _, p in ipairs(list) do
        kinds[p.kind] = (kinds[p.kind] or 0) + 1
        if not KINDS[p.kind] then bad[#bad + 1] = p.id .. ": kind " .. tostring(p.kind) end
        if (p.source or "") == "" or (p.target or "") == "" then bad[#bad + 1] = p.id .. ": languages" end
        if p.kind == "general" and p.levels ~= 10 then bad[#bad + 1] = p.id .. ": no difficulty levels" end
    end
    local parts = {}
    for k, n in pairs(kinds) do parts[#parts + 1] = k .. " " .. n end
    table.sort(parts)
    note(#list .. " packs: " .. table.concat(parts, ", "))
    eq(#bad, 0, table.concat(bad, "; "))
end)

slowTest("every installed dictionary loads, is graded and finds a common word", function()
    local list, bad, dropped = installedPacks(), {}, 0
    if #list == 0 then skip("no dictionary packs installed") end
    -- WoW cannot unload addons: packs dropped by an earlier run stay "loaded" but empty.
    local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    for _, p in ipairs(list) do
        if not p.loaded and isLoaded and isLoaded(p.id) then skip("packs dropped by an earlier run; /reload first") end
    end
    ns.EnsureDict() -- the current pair stays loaded; only other packs are dropped
    local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
    for _, p in ipairs(list) do
        local wasLoaded = p.loaded
        if not wasLoaded then
            local loaded, reason = load(p.id)
            if not (loaded and p.loaded) then bad[#bad + 1] = p.id .. ": not loaded (" .. tostring(reason) .. ")" end
        end
        if p.loaded then
            if not (next(p.buckets) or next(p.glossary) or p.concepts) then bad[#bad + 1] = p.id .. ": empty" end
            if p.kind == "general" then
                local source = p.source:match("^[^,]+")
                local found
                for _, w in ipairs(COMMON[source] or {}) do
                    local line = rawLine(p, w)
                    if line and line:sub(1, 1) == "@" then line = rawLine(p, line:sub(2)) end
                    if line then
                        found = w
                        local level = tonumber(line:match("^(%d+)\t"))
                        if not (level and level >= 1 and level <= 10) then bad[#bad + 1] = p.id .. ": " .. w .. " has no level" end
                        break
                    end
                end
                if not found then bad[#bad + 1] = p.id .. ": none of " .. table.concat(COMMON[source] or {}, ", ") end
            end
            if not wasLoaded then
                -- Packs outside the current language pair are dropped again to
                -- free memory; WoW cannot unload them, so they return after /reload.
                p.buckets, p.glossary, p.concepts, p.loaded = {}, {}, nil, false
                dropped = dropped + 1
                collectgarbage("collect")
            end
        end
        wait()
    end
    ns.Dict.ClearCache()
    note(("%d packs checked, %d loaded for this test and dropped: /reload before changing languages"):format(#list, dropped))
    eq(#bad, 0, table.concat(bad, "; "))
end)

-- Screen word lookup ----------------------------------------------------------

test("every word of wrapped text is reachable by the cursor", function()
    for _, justify in ipairs({ "LEFT", "CENTER", "RIGHT" }) do
        local fs = fontString(SAMPLE, 220, justify)
        local found, want = sweep(fs), tokens(SAMPLE)
        eq(table.concat(found, " "), table.concat(want, " "), justify)
    end
end)

-- A quest-length paragraph: line pitch errors add up over many lines.
local LONG_SAMPLE = SAMPLE .. " " .. SAMPLE .. " Long ago the druid Malfurion Stormrage "
    .. "was freed from his prison in the Emerald Dream, and the night elves rejoiced. " .. SAMPLE

test("every word of a long quest paragraph is reachable by the cursor", function()
    if not _G.QuestFont then skip("QuestFont missing") end
    local fs = fontString(LONG_SAMPLE, 270, "LEFT", "QuestFont")
    local found, want = sweep(fs), tokens(LONG_SAMPLE)
    eq(table.concat(found, " "), table.concat(want, " "))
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

test("chat messages are found under the cursor", function()
    -- Chat frames take no mouse input, so this goes through the geometry
    -- scan, which must survive restricted regions such as nameplates.
    local tried = 0
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local chat = _G["ChatFrame" .. i]
        if chat and chat:IsVisible() then
            -- The bottom visible line with readable text, laid out by an earlier frame.
            -- Protected |K text (the combat log) is unreadable and ignored.
            local fs
            for _, line in ipairs(chat.visibleLines or {}) do
                local t = line:GetText()
                if line:IsVisible() and type(t) == "string" and not ns.Hit.IsSecret(t)
                    and ns.Hit.StripEscapes(t):find("%a") then
                    fs = line
                    break
                end
            end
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

-- Swaps in its own word list and settings, so the player's words are not touched.
test("flashcard fits its texts and shows every string", function()
    local db, cards = ns.db, ns.db.cards
    local list = db.wordList
    local word = SAMPLE_WORD[ns.SourceLanguage()] or "dragon"
    db.cards = ns.CopyDefaults({ x = cards.x, y = cards.y }, ns.DEFAULTS.cards)
    ns.Cards.SetEnabled(false)
    db.wordList = { [ns.SourceLanguage()] = { [word] = { t = 1, n = 0, ctx = SAMPLE } } }
    local good, err = pcall(function()
        ns.Cards.Next()
        local card = ns.Cards.Card()
        eq(ns.Cards.Word(), word)
        contains(card.word:GetText(), word)
        note(("translation: %s"):format((card.meaning:GetText():gsub("%c", "; "))))
        ok(card.meaning:GetText() ~= ns.T.NOT_FOUND, "translation found")
        local height = 0
        for _, fs in ipairs(card.texts) do
            if (fs:GetText() or "") ~= "" then height = height + fs:GetStringHeight() end
        end
        note(("card %.0f x %.0f, texts %.0f"):format(card:GetWidth(), card:GetHeight(), height))
        ok(card:GetHeight() > height, "texts fit the card")
        for _, b in ipairs({ card.again, card.known }) do
            ok(b.label:GetStringWidth() > 0 and b.label:GetStringWidth() < b:GetWidth() - 8, "button label fits")
        end
        ok(type(card:IsMouseOver()) == "boolean", "IsMouseOver")
    end)
    db.cards, db.wordList = cards, list
    ns.Cards.Update()
    if not good then error(err, 0) end
end)

test("quiz asks a word and its texts fit", function()
    local db = ns.db
    local list = db.wordList
    local word = SAMPLE_WORD[ns.SourceLanguage()] or "dragon"
    local wasShown = ns.Quiz.Frame() and ns.Quiz.Frame():IsShown()
    db.wordList = { [ns.SourceLanguage()] = { [word] = { t = 1, n = 0, ctx = SAMPLE } } }
    local good, err = pcall(function()
        ns.Quiz.Open()
        local f = ns.Quiz.Frame()
        eq(ns.Quiz.Word(), word)
        contains(f.word:GetText(), word)
        local right
        for i, b in ipairs(f.options) do
            ok(b:IsShown(), "answer " .. i)
            note((b.right and "* " or "  ") .. b.label:GetText())
            ok(b.label:GetStringWidth() > 0, "answer " .. i .. " has a width")
            if b.right then right = i end
        end
        ok(f.context:GetBottom() >= f.options[1]:GetTop(), "question above the answers")
        ns.Quiz.Answer(right)
        eq(f.score:GetText(), ns.T.QUIZ_SCORE:format(1, 1))
        ok(f.options[right].icon:IsShown(), "marked right")
        ok(f.score:GetRight() <= f.lookup:GetLeft(), "score clear of the buttons")
        ok(f.options[#f.options]:GetBottom() >= f.next:GetTop(), "answers above the buttons")
        for _, b in ipairs({ f.next, f.lookup }) do
            ok(b:GetFontString():GetStringWidth() < b:GetWidth() - 8, "button label fits")
        end
        ns.Quiz.Next()
        eq(ns.Quiz.Word(), nil, "one word, one question")
        eq(f.word:GetText(), ns.T.QUIZ_DONE)
        ok(f.context:GetBottom() >= f.scroll:GetTop(), "score above the wrong words")
        ok(f.next:GetFontString():GetStringWidth() < f.next:GetWidth() - 8, "button label fits")
    end)
    db.wordList = list
    if wasShown then ns.Quiz.Open() elseif ns.Quiz.Frame() then ns.Quiz.Frame():Hide() end
    if not good then error(err, 0) end
end)

test("word list import fits its window and reads the text box", function()
    local db = ns.db
    local list = db.wordList
    local word = SAMPLE_WORD[ns.SourceLanguage()] or "dragon"
    local wasShown = ns.Lookup.IsShown()
    db.wordList = {}
    local good, err = pcall(function()
        ns.Lookup.ShowTab("book")
        local f = ns.Lookup.Frame()
        local left = f:GetLeft()
        for i, b in ipairs({ f.export, f.import, f.remove, f.quiz, f.cards }) do
            note(("%s %.0f / %.0f"):format(b:GetText(), b:GetFontString():GetStringWidth(), b:GetWidth()))
            ok(b:GetFontString():GetStringWidth() < b:GetWidth() - 8, "button label fits " .. i)
            ok(b:GetLeft() >= left, "button clear of the one before " .. i)
            left = b:GetRight()
        end
        ok(left <= f:GetRight(), "buttons inside the window")
        f.import:Click()
        local import = ns.Lookup.ImportFrame()
        ok(import.box:HasFocus(), "ready to paste")
        ok(import.hint:GetBottom() >= import.scroll:GetTop(), "hint above the text")
        ok(import.scroll:GetBottom() >= import.run:GetTop(), "text above the button")
        import.box:SetText(word .. ",,The " .. word .. "\nqqqqqq,1")
        import.run:Click()
        note(import.hint:GetText())
        note("left: " .. import.box:GetText())
        ok(import.hint:GetBottom() >= import.scroll:GetTop(), "result above the text")
        eq(ns.Wordbook.Count(), 1)
        eq(ns.Wordbook.Get(ns.Wordbook.List()[1]).ctx, "The " .. word)
        contains(import.box:GetText(), "qqqqqq")
    end)
    db.wordList = list
    if ns.Lookup.ImportFrame() then ns.Lookup.ImportFrame():Hide() end
    if ns.Lookup.Frame() then
        ns.Lookup.ShowTab("search")
        ns.Lookup.Frame():SetShown(wasShown)
    end
    if not good then error(err, 0) end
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

local function run(filter, fontLoaded)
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
    if not fontLoaded then log("  |cffff6060the bundled font did not load: texts may be blank and widths wrong|r") end
    local function finish(t, good, err)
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
            if t.slow then
                -- Resumed once per frame; errors cannot carry a stack across
                -- coroutine.yield, but ok/eq messages include the line.
                local co = coroutine.create(t.fn)
                local function resume()
                    local good, err = coroutine.resume(co)
                    if good and coroutine.status(co) ~= "dead" then
                        C_Timer.After(0, resume)
                        return
                    end
                    finish(t, good, err)
                    C_Timer.After(0, step)
                end
                resume()
                return
            end
            local good, err = xpcall(t.fn, function(e)
                if type(e) == "table" and e[SKIP] then return e end
                return tostring(e) .. "\n" .. debugstack(2, 3, 0)
            end)
            finish(t, good, err)
        end
        C_Timer.After(0, step) -- one test per frame keeps the script watchdog happy
    end
    step()
end

-- Right after login the bundled font may still be loading: texts would be
-- blank, here and in the log window, and measure too narrow.
local waiting
local function start(filter)
    local queued = waiting ~= nil
    waiting = filter or ""
    if queued then return end
    ns.UI.OnFontReady(function(loaded)
        local f = waiting
        waiting = nil
        run(f, loaded)
    end)
    if waiting then ns.Print("tests start once the font has loaded") end
end

SLASH_WOWDICTTEST1 = "/wowdicttest"
SLASH_WOWDICTTEST2 = "/wdt"
SlashCmdList.WOWDICTTEST = start

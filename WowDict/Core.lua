local ADDON, ns = ...

-- Entry point: saved settings, the hover driver, slash command and key
-- binding handlers. WowDict defines no globals beyond what WoW requires
-- (WowDictDB, SLASH_WOWDICT*, BINDING_*); packs and Bindings.xml reach it
-- through Blizzard's EventRegistry.

local Dict, Sources, UI, Gamepad = ns.Dict, ns.Sources, ns.UI, ns.Gamepad

-- Chat fonts cannot render every script, so chat messages are English unless
-- the interface language's text can show there (ns.ChatString); translations
-- and the settings use the display language (Locale.lua).
local L = {
    LOAD_FAILED = "Could not load dictionary %s (%s). Enable it in the AddOns list.",
    NO_PACKS = "No dictionary installed for %s. Install a WowDict language pack (\"WowDict: Any -> <language>\").",
    NO_TARGET = "No language pack installed: word lookup is off. Install a WowDict language pack "
        .. "(search \"WowDict: Any\" in the CurseForge app or on curseforge.com), then restart the game.",
    ENABLED = "Word lookup enabled",
    DISABLED = "Word lookup disabled",
    NO_PIN = "Nothing to pin (show a tooltip or select a UI element first)",
    ADDED = "Added to the word list: %s",
}
ns.L = L

ns.DEFAULTS = {
    enabled = true,
    modifier = "ALT",
    phonetic = true,
    preload = true,
    tooltipPanel = true,
    packLevels = {}, -- pack id -> lowest difficulty shown (packs with X-WowDict-Levels)
    minimap = { hide = false, angle = 210 },
    disabledPacks = {}, -- pack id -> true
    maxLines = 4,
    source = "AUTO", -- language of the game text; AUTO = client locale
    target = "AUTO", -- translation language; AUTO = the installed language pack's (none: lookup off)
    uiLanguage = "AUTO", -- interface language; AUTO = same as target, else the client's
    sources = { tooltip = true, quest = true, chat = true, nameplate = true, ui = true, reader = true },
    wordList = {}, -- game-text language -> word -> { t, n, ctx, s, b } (Wordbook.lua)
    -- Flashcards (Cards.lua); times in seconds, show 0 = until the next word.
    cards = { enabled = false, interval = 20, show = 0, reveal = 5, context = true, hideInCombat = true },
}

ns.SOURCE_NAMES = { "tooltip", "quest", "chat", "nameplate", "reader", "ui" }
ns.MODIFIERS = { "ALT", "CTRL", "SHIFT", "NONE" }

local function copyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            copyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end
ns.CopyDefaults = copyDefaults

function ns.Print(msg)
    local frame = DEFAULT_CHAT_FRAME
    if frame then frame:AddMessage("|cff33ff99WowDict|r: " .. tostring(msg)) end
end

-- Chinese and Japanese only render in chat on Chinese clients.
local CJK_UI = { zhCN = true, zhTW = true, jaJP = true }
local CJK_CLIENT = { zhCN = true, zhTW = true }

-- Chat text for key in the interface language when the chat font can show
-- it, else English (L).
function ns.ChatString(key)
    local ui = ns.UILanguage()
    if ns.T and ns.T[key] and (not CJK_UI[ui] or CJK_CLIENT[GetLocale and GetLocale() or "enUS"]) then
        return ns.T[key]
    end
    return L[key]
end

function ns.IsModifierDown(mod)
    if mod == "NONE" then return true end
    if mod == "CTRL" then return IsControlKeyDown() end
    if mod == "SHIFT" then return IsShiftKeyDown() end
    return IsAltKeyDown()
end

-- Language pair ---------------------------------------------------------------

function ns.SourceLanguage()
    local s = ns.db and ns.db.source
    if not s or s == "AUTO" then s = GetLocale and GetLocale() or "enUS" end
    if s == "enGB" then s = "enUS" end
    return s
end

-- Translation language: the chosen one, else the one an installed language
-- pack provides. nil when no language pack is installed.
function ns.TargetLanguage()
    local t = ns.db and ns.db.target
    if t and t ~= "AUTO" then return t end
    return ns.Packs.Targets(ns.SourceLanguage())[1]
end

-- Interface language: follows the translation language unless set.
function ns.UILanguage()
    local ui = ns.db and ns.db.uiLanguage
    if ui and ui ~= "AUTO" then return ui end
    return ns.TargetLanguage() or ns.SourceLanguage()
end

-- Applies the languages right away; packs load in EnsureDict.
function ns.ApplyLanguage()
    ns.Packs.Discover()
    Dict.SetSource(ns.SourceLanguage())
    local target = ns.TargetLanguage()
    Dict.SetTarget(target)
    ns.Locale.Set(ns.UILanguage())
end

local activated, warned = false, false
function ns.EnsureDict()
    if activated then return Dict.IsLoaded() end
    activated = true
    local source, target = ns.SourceLanguage(), ns.TargetLanguage()
    if not target then
        if not warned then
            warned = true
            ns.Print(L.NO_TARGET)
        end
        return false
    end
    local active, failed = ns.Packs.Activate(source, target, ns.db and ns.db.disabledPacks)
    if not warned then
        warned = true
        for id, reason in pairs(failed) do ns.Print(L.LOAD_FAILED:format(id, tostring(reason))) end
        if #active == 0 and not next(failed) then
            ns.Print(L.NO_PACKS:format(source .. " -> " .. target))
        end
    end
    return #active > 0
end

-- For tests and language switches.
function ns.ResetDict()
    activated, warned = false, false
end

-- Turns a dictionary pack on or off right away. A disabled pack is not
-- loaded at all; turning a loaded pack off frees its memory after /reload.
function ns.SetPackEnabled(id, on)
    ns.db.disabledPacks[id] = (not on) or nil
    ns.ResetDict()
    ns.EnsureDict()
end

-- Lowest difficulty shown for a pack (1 = every word).
function ns.PackLevel(id)
    return ns.db and ns.db.packLevels[id] or 1
end

function ns.SetPackLevel(id, level)
    local p
    for _, x in ipairs(ns.Packs.All()) do
        if x.id == id then p = x end
    end
    local max = p and p.levels or 10
    level = math.max(1, math.min(max, math.floor(tonumber(level) or 1)))
    ns.db.packLevels[id] = level > 1 and level or nil
    Dict.ClearCache()
    return level
end

-- Lookup for a hit from Sources.FindAt. Returns popup text or nil.
function ns.DescribeHit(hit, db)
    local words = {}
    for i, t in ipairs(hit.tokens) do words[i] = t.text end
    local entry, i, j, filtered, headword
    if hit.chars then
        -- Chinese: segment around the character under the cursor.
        entry, i, j, filtered = Dict.LookupCJK(hit.chars, hit.charIndex)
        if entry then
            local cs = {}
            for k = i, j do cs[#cs + 1] = hit.chars[k].ch end
            headword = table.concat(cs)
            hit.span = { i, j }
        end
    else
        entry, i, j, filtered = Dict.LookupAt(words, hit.index)
        if entry then headword = table.concat(words, " ", i, j) end
    end
    local parts = {}
    -- Item, spell, zone and NPC names: try the whole line first.
    if hit.source == "tooltip" or hit.source == "nameplate" or (entry == nil) then
        local whole = Dict.LookupPhrase(hit.line)
        -- An untranslated WoW name (Japanese) adds nothing next to a real meaning.
        if whole and (not entry or (whole.key ~= entry.key and not whole.untranslatedWow)) then
            parts[#parts + 1] = UI.FormatEntry(whole, hit.line, db)
            -- A name found only as a whole line is the word to learn.
            if not entry and not whole.compound then hit.word = whole.lemma or whole.key end
        end
    end
    if entry then
        parts[#parts + 1] = UI.FormatEntry(entry, headword, db)
        hit.word = entry.compound and entry.form or entry.lemma or entry.key
    end
    if #parts == 0 then
        -- Too easy for the user's difficulty setting: stay quiet.
        if filtered then return nil end
        -- Still answer, so the user can tell lookup works but the word is unknown.
        return UI.FormatNotFound(words[hit.index])
    end
    return table.concat(parts, "\n\n")
end

-- Sentence around the hovered word, from the whole text (a wrapped row is
-- only a fragment). Falls back to the hovered row.
function ns.HitSentence(hit)
    local text, pos = hit.text, hit.pos
    if type(text) ~= "string" or not pos or pos < 1 or pos > #text then return hit.line end
    local first, last = 1, #text + 1
    local function cut(c)
        if c <= pos then
            if c > first then first = c end
        elseif c < last then
            last = c
        end
    end
    for c in text:gmatch("[%.!?]+[\"')%]]*()%s") do cut(c) end
    for c in text:gmatch("\n()") do cut(c) end
    for _, mark in ipairs({ "\227\128\130", "\239\188\129", "\239\188\159" }) do -- 。！？
        local init = 1
        while true do
            local _, e = text:find(mark, init, true)
            if not e then break end
            cut(e + 1)
            init = e + 1
        end
    end
    local s = text:sub(first, last - 1):gsub("[%s%c]+", " "):gsub("^ ", ""):gsub(" $", "")
    return s ~= "" and s or hit.line
end

-- Hover driver ----------------------------------------------------------------

local INTERVAL = 0.05
local REFRESH = 0.5
-- Seconds on one word before it goes to the word list (passing over does not).
local DWELL = UI.DWELL
local driver = CreateFrame("Frame")
local elapsed, sinceRefresh = 0, 0
local lastX, lastY, lastSig, lastText, lastSpan
local lastWord, lastLine, dwell
local hovering = false

local function stopHover()
    if hovering then
        hovering = false
        lastSig, lastText, lastX, lastY, lastSpan = nil, nil, nil, nil, nil
        lastWord, lastLine, dwell = nil, nil, nil
        UI.Hide()
    end
end

local function dwellProgress()
    if not lastWord then return nil end
    return dwell and dwell / DWELL or 1
end

local function hitSig(hit)
    return tostring(hit.fontString) .. "\0" .. hit.line .. "\0" .. hit.index .. "\0" .. (hit.charIndex or 0)
end

-- Word the hover driver is on, nil over unknown words (while there is one,
-- the tooltip panel adds nothing to the word list).
function ns.HoverWord()
    return hovering and lastWord or nil
end

-- The hovered word stayed long enough: count the lookup; a new word is
-- added and announced in the popup and chat.
local function addHovered()
    if not ns.Wordbook.Seen(lastWord, lastLine) then return end
    lastText = lastText .. "\n" .. UI.COLORS.GREEN .. UI.Escape(ns.T.ADDED:format(lastWord)) .. "|r"
    sinceRefresh = REFRESH -- redraw the popup with the new line
    ns.Print(ns.ChatString("ADDED"):format(lastWord))
end

local function onUpdate(_, dt)
    elapsed = elapsed + dt
    if elapsed < INTERVAL then return end
    local step = elapsed
    sinceRefresh = sinceRefresh + elapsed
    elapsed = 0
    local db = ns.db
    if not db or not db.enabled or not ns.IsModifierDown(db.modifier) then
        stopHover()
        return
    end
    if hovering and lastWord and dwell then
        -- The mouse must stay still: any movement restarts the countdown.
        local mx, my = GetCursorPosition()
        if mx ~= lastX or my ~= lastY then
            dwell = 0
        else
            dwell = dwell + step
        end
        if dwell >= DWELL then
            -- The text may have scrolled or moved under a still cursor since
            -- the last refresh: only count the word still under it.
            local ok, hit = pcall(Sources.FindAt, mx, my, db.sources)
            if ok and hit and hitSig(hit) == lastSig then
                dwell = nil
                -- The text around the hovered row may have changed too.
                lastLine = ns.HitSentence(hit)
                addHovered()
            else
                dwell = 0
                sinceRefresh = REFRESH
            end
        end
        UI.SetDwell(dwellProgress())
    end
    local cx, cy = GetCursorPosition()
    if cx == lastX and cy == lastY and sinceRefresh < REFRESH then return end
    lastX, lastY, sinceRefresh = cx, cy, 0

    local ok, hit = pcall(Sources.FindAt, cx, cy, db.sources)
    if not ok or not hit then
        stopHover()
        return
    end
    local sig = hitSig(hit)
    local text = lastText
    if sig ~= lastSig then
        if not ns.EnsureDict() then return end
        local okText, described = pcall(ns.DescribeHit, hit, db)
        if not okText or not described then
            stopHover()
            return
        end
        text, lastText, lastSig, lastSpan = described, described, sig, hit.span
        lastWord, lastLine, dwell = hit.word, ns.HitSentence(hit), 0
    end
    hovering = true
    -- Re-anchor every time: the window, tooltip or nameplate may have moved.
    -- Chinese: highlight just the segmented word (recomputed: the text may move).
    local rect = (hit.chars and lastSpan) and ns.Hit.CharRect(hit, lastSpan[1], lastSpan[2]) or hit.rect
    UI.ShowHighlight(rect)
    UI.ShowPopup(text, { rect = rect }, dwellProgress())
end
driver:SetScript("OnUpdate", onUpdate)

-- Commands & bindings -----------------------------------------------------------

function ns.SetEnabled(on)
    ns.db.enabled = on and true or false
    if not on then stopHover() end
    ns.Print(on and L.ENABLED or L.DISABLED)
end

function ns.Toggle()
    ns.SetEnabled(not ns.db.enabled)
end

local function openReader()
    local text, title = Gamepad.GetPinText()
    if not text then
        ns.Print(L.NO_PIN)
        return false
    end
    if not ns.EnsureDict() then return false end
    return UI.ShowReader(text, title)
end

function ns.Pin()
    if UI.IsReaderShown() then
        UI.HideReader()
        return
    end
    -- Without a cursor, start on the first word right away.
    if openReader() and Gamepad.IsGamepadUI() then UI.StepReader(1, ns.db) end
end

local function step(delta)
    if not UI.IsReaderShown() and not openReader() then return end
    ns.EnsureDict()
    UI.StepReader(delta, ns.db)
end

function ns.NextWord() step(1) end

function ns.PrevWord() step(-1) end

function ns.LookupText(text)
    if not ns.EnsureDict() then return nil end
    local words = {}
    for _, t in ipairs(ns.Hit.Tokenize(text or "")) do words[#words + 1] = t.text end
    if #words == 0 then return nil end
    local entry = Dict.LookupPhrase(text) or (#words == 1 and Dict.LookupWord(words[1]))
    if not entry then
        local e, i, j = Dict.LookupAt(words, 1)
        if e then return UI.FormatEntry(e, table.concat(words, " ", i, j), ns.db) end
        return UI.FormatNotFound(text)
    end
    return UI.FormatEntry(entry, text, ns.db)
end

-- /wd opens the dictionary window; /wd <text> looks the text up there.
-- Everything else lives in the settings window and key bindings.
local function slash(msg)
    ns.Lookup.Open(((msg or ""):gsub("^%s+", ""):gsub("%s+$", "")))
end

SLASH_WOWDICT1 = "/wowdict"
SLASH_WOWDICT2 = "/wd"
SlashCmdList.WOWDICT = slash
ns.Slash = slash

BINDING_HEADER_WOWDICT = "WowDict"
BINDING_NAME_WOWDICT_TOGGLE = "Toggle word lookup"
BINDING_NAME_WOWDICT_PIN = "Pin tooltip / selected text to the reader"
BINDING_NAME_WOWDICT_NEXT = "Reader: next word"
BINDING_NAME_WOWDICT_PREV = "Reader: previous word"
BINDING_NAME_WOWDICT_LOOKUP = "Open dictionary window"
BINDING_NAME_WOWDICT_CARDS = "Show or hide flashcards"
BINDING_NAME_WOWDICT_QUIZ = "Open or close the word list quiz"

-- Bindings.xml: EventRegistry:TriggerEvent("WowDict.Binding", action)
local BINDINGS = {
    TOGGLE = function() ns.Toggle() end,
    PIN = function() ns.Pin() end,
    NEXT = function() ns.NextWord() end,
    PREV = function() ns.PrevWord() end,
    LOOKUP = function() ns.Lookup.Toggle() end,
    CARDS = function() ns.Cards.Toggle() end,
    QUIZ = function() ns.Quiz.Toggle() end,
}
function ns.RunBinding(action)
    local f = BINDINGS[action]
    if f then f() end
end
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("WowDict.Binding", function(_, action) ns.RunBinding(action) end, ns)
end

-- Startup -------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        WowDictDB = copyDefaults(type(WowDictDB) == "table" and WowDictDB or {}, ns.DEFAULTS)
        ns.db = WowDictDB
        ns.db.minLevel = nil -- replaced by per-dictionary packLevels
        Dict.SetLevelProvider(ns.PackLevel)
        ns.ApplyLanguage()
        local ok, err = pcall(ns.Options.Register)
        if not ok then ns.Print("options: " .. tostring(err)) end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_REGEN_ENABLED" then
        if event == "PLAYER_LOGIN" then
            ns.MinimapButton.Update()
            -- After the preload below: the first flashcard needs the dictionary.
            C_Timer.After(5, ns.Cards.Update)
        end
        if not (ns.db and ns.db.preload) or Dict.IsLoaded() then return end
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        -- Load the dictionary shortly after login so the first lookup is instant.
        C_Timer.After(3, function()
            if not Dict.IsLoaded() then ns.EnsureDict() end
        end)
    end
end)

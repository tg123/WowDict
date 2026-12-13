local ADDON, ns = ...

-- Entry point: saved settings, the hover driver, slash commands and key
-- binding handlers. Exposed as the global WowDict for dictionary packs and
-- Bindings.xml.
_G.WowDict = ns

local Dict, Sources, UI, Gamepad = ns.Dict, ns.Sources, ns.UI, ns.Gamepad

-- Chat fonts cannot render every script, so chat messages are English;
-- translations and the settings use the display language (Locale.lua).
local L = {
    LOAD_FAILED = "Could not load dictionary %s (%s). Enable it in the AddOns list.",
    NO_PACKS = "No dictionary installed for %s. Install a WowDict dictionary pack (e.g. WowDict_enUS_zhCN).",
    ENABLED = "Word lookup enabled",
    DISABLED = "Word lookup disabled",
    MODIFIER = "Lookup key: %s",
    SOURCE = "Source %s: %s",
    DEBUG = "Within 3 seconds, move the mouse onto a word and hold the lookup key...",
    NO_PIN = "Nothing to pin (show a tooltip or select a UI element first)",
    HELP = {
        "/wd [word] - open the dictionary window (and look up the word)",
        "/wd config - open settings",
        "/wd on | off - enable/disable word lookup",
        "/wd mod alt | ctrl | shift | none - lookup key (none = hover only)",
        "/wd source tooltip|quest|chat|nameplate|ui|reader on|off",
        "/wd panel on | off - WoW names next to tooltips",
        "/wd minimap - show/hide the minimap button",
        "/wd pin - copy the current tooltip into the reader window",
        "/wd level 1-10 [dictionary] - only show words of this difficulty and up",
        "/wd packs - list installed dictionaries",
        "/wd pack <name> on|off - enable/disable a dictionary",
        "/wd debug - report what is under the mouse after 3 seconds",
    },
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
    target = "AUTO", -- translation language; AUTO = zhCN if installed, else first available
    sources = { tooltip = true, quest = true, chat = true, nameplate = true, ui = true, reader = true },
}

ns.SOURCE_NAMES = { "tooltip", "quest", "chat", "nameplate", "ui", "reader" }
ns.MODIFIERS = { "ALT", "CTRL", "SHIFT", "NONE" }
ns.PREFERRED_TARGET = "zhCN"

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

function ns.TargetLanguage()
    local t = ns.db and ns.db.target
    local targets = ns.Packs.Targets(ns.SourceLanguage())
    if t and t ~= "AUTO" then return t end
    for _, x in ipairs(targets) do
        if x == ns.PREFERRED_TARGET then return x end
    end
    return targets[1] or ns.PREFERRED_TARGET
end

-- Applies the display language right away; packs load in EnsureDict.
function ns.ApplyLanguage()
    ns.Packs.Discover()
    Dict.SetSource(ns.SourceLanguage())
    ns.Locale.Set(ns.TargetLanguage())
end

local activated, warned = false, false
function ns.EnsureDict()
    if activated then return Dict.IsLoaded() end
    activated = true
    local source, target = ns.SourceLanguage(), ns.TargetLanguage()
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
    local entry, i, j, filtered = Dict.LookupAt(words, hit.index)
    local parts = {}
    -- Item, spell, zone and NPC names: try the whole line first.
    if hit.source == "tooltip" or hit.source == "nameplate" or (entry == nil) then
        local whole = Dict.LookupPhrase(hit.line)
        if whole and (not entry or whole.key ~= entry.key) then
            parts[#parts + 1] = UI.FormatEntry(whole, hit.line, db)
        end
    end
    if entry then
        parts[#parts + 1] = UI.FormatEntry(entry, table.concat(words, " ", i, j), db)
    end
    if #parts == 0 then
        -- Too easy for the user's difficulty setting: stay quiet.
        if filtered then return nil end
        -- Still answer, so the user can tell lookup works but the word is unknown.
        return UI.FormatNotFound(words[hit.index])
    end
    return table.concat(parts, "\n\n")
end

-- Hover driver ----------------------------------------------------------------

local INTERVAL = 0.05
local REFRESH = 0.5
local driver = CreateFrame("Frame")
local elapsed, sinceRefresh = 0, 0
local lastX, lastY, lastSig, lastText
local hovering = false

local function stopHover()
    if hovering then
        hovering = false
        lastSig, lastText, lastX, lastY = nil, nil, nil, nil
        UI.Hide()
    end
end

local function onUpdate(_, dt)
    elapsed = elapsed + dt
    if elapsed < INTERVAL then return end
    sinceRefresh = sinceRefresh + elapsed
    elapsed = 0
    local db = ns.db
    if not db or not db.enabled or not ns.IsModifierDown(db.modifier) then
        stopHover()
        return
    end
    local cx, cy = GetCursorPosition()
    if cx == lastX and cy == lastY and sinceRefresh < REFRESH then return end
    lastX, lastY, sinceRefresh = cx, cy, 0

    local ok, hit = pcall(Sources.FindAt, cx, cy, db.sources)
    if not ok or not hit then
        stopHover()
        return
    end
    local sig = tostring(hit.fontString) .. "\0" .. hit.line .. "\0" .. hit.index
    local text = lastText
    if sig ~= lastSig then
        if not ns.EnsureDict() then return end
        local okText, described = pcall(ns.DescribeHit, hit, db)
        if not okText or not described then
            stopHover()
            return
        end
        text, lastText, lastSig = described, described, sig
    end
    hovering = true
    -- Re-anchor every time: the window, tooltip or nameplate may have moved.
    UI.ShowHighlight(hit.rect)
    UI.ShowPopup(text, { rect = hit.rect })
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
    ns.EnsureDict()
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
    ns.EnsureDict()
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

-- Chat cannot render Chinese, so lookups are shown in the popup for a while.
local lookupShownAt
function ns.ShowLookup(text)
    local result = ns.LookupText(text)
    if not result then return end
    UI.ShowPopup(result)
    local shownAt = GetTime()
    lookupShownAt = shownAt
    C_Timer.After(8, function()
        if lookupShownAt == shownAt and not hovering then UI.Hide() end
    end)
end

-- Prints what the hover driver sees, for diagnosing clients/UI modes.
-- Reports 3 seconds after /wd debug so the mouse can be moved onto a word
-- and the lookup key held first.
local function debugReport()
    local db = ns.db or {}
    local cx, cy = GetCursorPosition()
    local foci = Sources.MouseFoci()
    local names = {}
    for i, f in ipairs(foci) do
        names[i] = (f.GetName and f:GetName()) or tostring(f)
    end
    ns.Print(("enabled=%s modifier=%s altDown=%s gamepadUI=%s dictLoaded=%s"):format(
        tostring(db.enabled), tostring(db.modifier), tostring(IsAltKeyDown()),
        tostring(Gamepad.IsGamepadUI()), tostring(Dict.IsLoaded())))
    ns.Print("font=" .. tostring((UI.GetFont():GetFont())) .. " popupFont="
        .. tostring(WowDictPopup and (WowDictPopup.text:GetFont())))
    ns.Print(("cursor=%.0f,%.0f foci=%d [%s] GetMouseFoci=%s"):format(
        cx or -1, cy or -1, #foci, table.concat(names, ", "), tostring(GetMouseFoci ~= nil)))
    local ok, hit = pcall(Sources.FindAt, cx, cy, db.sources)
    if not ok then
        ns.Print("FindAt error: " .. tostring(hit))
    elseif hit then
        ns.Print(("hit source=%s word=%s line=%s"):format(hit.source, hit.tokens[hit.index].text, hit.line))
    else
        ns.Print("hit=nil")
    end
    -- Every text under the cursor, regardless of frame bounds, and whether the
    -- word engine finds a word in it.
    local okAll, all = pcall(Sources.AllFontStringsAt, cx, cy)
    if okAll then
        for i = 1, math.min(#all, 5) do
            local fs = all[i]
            local parent = fs:GetParent()
            local pname = parent and parent.GetName and parent:GetName() or "?"
            local t = fs:GetText()
            local okHit, h = pcall(ns.Hit.FromFontString, fs, cx, cy)
            ns.Print(("text[%d] parent=%s word=%s text=%s"):format(i, tostring(pname),
                okHit and h and h.tokens[h.index].text or (okHit and "nil" or tostring(h)),
                type(t) == "string" and t:sub(1, 40) or tostring(t)))
        end
        ns.Print(("texts under cursor: %d"):format(#all))
    end
end

function ns.Debug()
    ns.Print(L.DEBUG)
    C_Timer.After(3, debugReport)
end

local function slash(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    local db = ns.db
    if cmd == "" then
        ns.Lookup.Open()
    elseif cmd == "config" or cmd == "options" or cmd == "settings" then
        ns.Options.Open()
    elseif cmd == "on" then
        ns.SetEnabled(true)
    elseif cmd == "off" then
        ns.SetEnabled(false)
    elseif cmd == "toggle" then
        ns.Toggle()
    elseif cmd == "mod" or cmd == "modifier" then
        local m = rest:upper()
        if m == "CONTROL" then m = "CTRL" end
        if tContains(ns.MODIFIERS, m) then db.modifier = m end
        ns.Print(L.MODIFIER:format(db.modifier))
    elseif cmd == "source" then
        local name, state = rest:lower():match("^(%S+)%s*(%S*)$")
        if name and db.sources[name] ~= nil then
            if state == "on" then
                db.sources[name] = true
            elseif state == "off" then
                db.sources[name] = false
            else
                db.sources[name] = not db.sources[name]
            end
            ns.Print(L.SOURCE:format(name, db.sources[name] and "on" or "off"))
        else
            ns.Print(table.concat(ns.SOURCE_NAMES, ", "))
        end
    elseif cmd == "lookup" or cmd == "l" or cmd == "dict" then
        ns.Lookup.Open(rest)
    elseif cmd == "minimap" then
        ns.MinimapButton.SetShown(db.minimap.hide)
    elseif cmd == "panel" then
        if rest == "on" or rest == "off" then db.tooltipPanel = rest == "on" else db.tooltipPanel = not db.tooltipPanel end
        ns.Print("tooltip panel: " .. (db.tooltipPanel and "on" or "off"))
    elseif cmd == "level" then
        -- /wd level N [pack]: without a pack, applies to every pack with levels.
        local n, id = rest:match("^(%d+)%s*(%S*)$")
        for _, p in ipairs(ns.Packs.All()) do
            if p.levels and (not id or id == "" or id == p.id) then
                if n then ns.SetPackLevel(p.id, n) end
                ns.Print(("%s: level %d and up (1 = all, %d = rarest)"):format(p.id, ns.PackLevel(p.id), p.levels))
            end
        end
    elseif cmd == "pack" then
        local id, state = rest:match("^(%S+)%s*(%S*)$")
        if id then
            local on = state == "on" or (state ~= "off" and db.disabledPacks[id] ~= nil)
            ns.SetPackEnabled(id, on)
            ns.Print(id .. ": " .. (on and "on" or "off"))
        end
    elseif cmd == "packs" then
        ns.Print(("language: %s -> %s"):format(ns.SourceLanguage(), ns.TargetLanguage()))
        for _, p in ipairs(ns.Packs.All()) do
            ns.Print(("%s [%s %s->%s]%s%s"):format(p.id, p.kind, tostring(p.source), tostring(p.target),
                p.loaded and " loaded" or "", db.disabledPacks[p.id] and " disabled" or ""))
        end
    elseif cmd == "pin" then
        ns.Pin()
    elseif cmd == "debug" then
        ns.Debug()
    elseif cmd == "help" or cmd == "?" then
        for _, line in ipairs(L.HELP) do ns.Print(line) end
    else
        -- Anything else is a word or phrase to look up.
        ns.Lookup.Open(msg)
    end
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
        if event == "PLAYER_LOGIN" then ns.MinimapButton.Update() end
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

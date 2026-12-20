local _, ns = ...

-- Side panel next to tooltips listing the WoW-specific terms in them: official
-- names of items, spells, NPCs, zones and factions, and words that are
-- WoW coinages rather than English. Always on (no hovering needed, so it also
-- works with the gamepad UI). Tooltips are only read, never modified.
-- Holding the lookup key while the panel is up adds its terms to the word list
-- after UI.DWELL seconds (progress bar along the panel's bottom edge).
local Hit, Dict, UI, Sources = ns.Hit, ns.Dict, ns.UI, ns.Sources
local TooltipPanel = {}
ns.TooltipPanel = TooltipPanel

TooltipPanel.WATCH = { "GameTooltip", "ItemRefTooltip" }
local MAX_ITEMS = 10
local INTERVAL = 0.1
local PANEL_WIDTH = 240

-- Japanese has no official names: recognized WoW terms fall back to their
-- general definition, then to the untranslated label.
local function wowText(e, learned)
    return e and (e.official or (learned and e.wowWord) or e.wow or (e.knownWow and e.defs[1])
        or (e.untranslatedWow and ns.T.WOW_UNTRANSLATED))
end

-- lines: array of plain strings. Returns { {en=, zh=, key=, line=}, ... }.
function TooltipPanel.Collect(lines)
    local items, seen = {}, {}
    local function add(en, key, zh, line)
        if #items >= MAX_ITEMS or seen[key] or not zh or zh == "" then return end
        seen[key] = true
        items[#items + 1] = { en = en, zh = zh, key = key, line = line }
    end
    for _, line in ipairs(lines) do
        local tokens = Hit.Tokenize(line)
        local words = {}
        for i, t in ipairs(tokens) do words[i] = t.text end
        local n = #words
        local covered = {}
        if n >= 1 then
            -- The whole line is a name (tooltip titles: items, spells, NPCs, zones, UI terms).
            local key = Dict.PhraseKey(words, 1, n)
            local e = key and Dict.Get(key)
            if e and e.untranslatedWow and n == 1 then
                e = Dict.LookupWord(words[1])
                key = e and (e.lemma or e.key)
            end
            local zh = wowText(e, true)
            -- Multi-word names always; single words when WoW-only, in the
            -- glossary, or real English not hidden by the difficulty setting.
            if zh and (n > 1 or e.coined or e.wow or not e.generalFiltered) then
                add(table.concat(words, " "), key, zh, line)
                for i = 1, n do covered[i] = true end
            end
        end
        -- Names inside the line ("... slay Young Nightsabers in Shadowglen").
        local i = 1
        while i <= n do
            local matched = false
            for len = math.min(4, n - i + 1), 2, -1 do
                if not covered[i] then
                    local key = Dict.PhraseKey(words, i, i + len - 1)
                    local e = key and Dict.Get(key)
                    local zh = wowText(e)
                    if zh then
                        add(table.concat(words, " ", i, i + len - 1), key, zh, line)
                        for k = i, i + len - 1 do covered[k] = true end
                        i = i + len
                        matched = true
                        break
                    end
                end
            end
            if not matched then
                if not covered[i] then
                    local e = Dict.LookupWord(words[i])
                    if e and (e.coined or e.untranslatedWow or (e.wow and #e.defs == 0)) then
                        add(words[i], e.lemma or e.key, wowText(e, true), line)
                    end
                end
                i = i + 1
            end
        end
    end
    return items
end

local panels = {}

local function getPanel(tip)
    local p = panels[tip]
    if p then return p end
    p = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    p:SetFrameStrata("TOOLTIP")
    p:SetClampedToScreen(true)
    p:EnableMouse(false)
    UI.Backdrop(p, 0.9)
    p.text = p:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(p.text)
    p.text:SetPoint("TOPLEFT", 8, -8)
    p.text:SetWidth(PANEL_WIDTH - 16)
    p.text:SetJustifyH("LEFT")
    UI.AddDwellBar(p)
    p:Hide()
    panels[tip] = p
    return p
end

function TooltipPanel.Render(items)
    local C, esc = UI.COLORS, UI.Escape
    local lines = {}
    for _, it in ipairs(items) do
        lines[#lines + 1] = C.GOLD .. esc(it.en) .. "|r  " .. C.WHITE .. esc(it.zh) .. "|r"
    end
    return table.concat(lines, "\n")
end

local function place(p, tip)
    p:ClearAllPoints()
    local right = tip:GetRight()
    local screen = UIParent:GetRight() or 0
    local k = tip:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if right and right * k + PANEL_WIDTH > screen then
        p:SetPoint("TOPRIGHT", tip, "TOPLEFT", -2, 0)
    else
        p:SetPoint("TOPLEFT", tip, "TOPRIGHT", 2, 0)
    end
end

local state = {}

local function setText(p, text)
    p.text:SetText(text)
    p:SetSize(PANEL_WIDTH, p.text:GetStringHeight() + 16)
end

-- The lookup key held on a shown panel with the mouse still: fill the bar,
-- then count a lookup of each term, adding (and announcing) the ones not yet
-- listed. Once per tooltip. Moving the mouse restarts the countdown.
local function dwellStep(p, st, dt)
    local db = ns.db
    local x, y = GetCursorPosition()
    local moved = x ~= st.cx or y ~= st.cy
    st.cx, st.cy = x, y
    if not ns.IsModifierDown(db.modifier) or (moved and not st.done) then
        st.dwell = 0
        UI.SetDwellBar(p, nil)
        return
    end
    if not st.done then
        st.dwell = st.dwell + (dt or 0)
        if st.dwell < UI.DWELL then
            UI.SetDwellBar(p, st.dwell / UI.DWELL)
            return
        end
        st.done = true
        -- The hover driver counts the word under the cursor itself.
        local hovered = ns.HoverWord and ns.HoverWord()
        local names = {}
        for _, it in ipairs(st.items) do
            if it.key ~= hovered and ns.Wordbook.Seen(it.key, it.line) then names[#names + 1] = it.en end
        end
        if #names > 0 then
            names = table.concat(names, ", ")
            setText(p, TooltipPanel.Render(st.items) .. "\n" .. UI.COLORS.GREEN
                .. UI.Escape(ns.T.ADDED:format(names)) .. "|r")
            ns.Print(ns.L.ADDED:format(names))
        end
    end
    UI.SetDwellBar(p, 1)
end

-- dt: seconds since the last update (for the dwell bar).
function TooltipPanel.Update(tip, dt)
    local p = panels[tip]
    local db = ns.db
    if not (db and db.enabled and db.tooltipPanel and tip and tip:IsVisible() and Dict.IsLoaded()) then
        if p then p:Hide() end
        state[tip] = nil
        return
    end
    local lines = Sources.TooltipLines(tip)
    local sig = table.concat(lines, "\n")
    local st = state[tip]
    if not st or st.sig ~= sig then
        local items = TooltipPanel.Collect(lines)
        st = { sig = sig, has = #items > 0, items = items, dwell = 0 }
        state[tip] = st
        if st.has then
            p = getPanel(tip)
            setText(p, TooltipPanel.Render(items))
        end
    end
    if st.has then
        place(p, tip)
        dwellStep(p, st, dt)
        p:Show()
    elseif p then
        p:Hide()
    end
end

local driver = CreateFrame("Frame")
local elapsed = 0
driver:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < INTERVAL then return end
    local step = elapsed
    elapsed = 0
    for _, name in ipairs(TooltipPanel.WATCH) do
        local tip = _G[name]
        if tip then
            local ok = pcall(TooltipPanel.Update, tip, step)
            if not ok and panels[tip] then panels[tip]:Hide() end
        end
    end
end)

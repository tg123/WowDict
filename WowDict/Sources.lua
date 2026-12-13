local _, ns = ...

-- Finds FontStrings under the cursor and classifies them into sources:
-- tooltip, quest, chat, nameplate, ui. Read-only; never touches secure state.
local Hit = ns.Hit
local Sources = {}
ns.Sources = Sources

Sources.TOOLTIPS = {
    "WowDictReader",
    "ItemRefTooltip", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2",
    "ShoppingTooltip1", "ShoppingTooltip2", "EmbeddedItemTooltip", "GameTooltip",
}

local QUEST_NAMES = { "^Quest", "^Gossip", "^ItemText", "^Greeting", "^OpenMail", "^Immersion", "^Storyline" }

local MAX_DEPTH = 14
local MAX_NODES = 600

local function forbidden(obj)
    return obj.IsForbidden and obj:IsForbidden()
end

local function safeName(frame)
    local name = frame.GetName and frame:GetName()
    if type(name) == "string" and not Hit.IsSecret(name) then return name end
    return nil
end

-- Classifies a frame by walking up its ancestors.
function Sources.Classify(frame)
    local f, depth = frame, 0
    while f and depth < 20 do
        local t = f.GetObjectType and f:GetObjectType()
        if t == "GameTooltip" then return "tooltip" end
        if t == "ScrollingMessageFrame" then return "chat" end
        local name = safeName(f)
        if name then
            if name == "WowDictReader" then return "reader" end
            if name:find("^ChatFrame%d") then return "chat" end
            if name:find("^NamePlate") then return "nameplate" end
            for _, pat in ipairs(QUEST_NAMES) do
                if name:find(pat) then return "quest" end
            end
        end
        f = f.GetParent and f:GetParent()
        depth = depth + 1
    end
    return "ui"
end

local function contains(obj, x, y)
    local l, r, t, b = obj:GetLeft(), obj:GetRight(), obj:GetTop(), obj:GetBottom()
    if not l or Hit.IsSecret(l) then return false end
    return x >= l and x <= r and y >= b and y <= t
end

local function cursorIn(obj, cx, cy)
    local s = obj:GetEffectiveScale()
    return contains(obj, cx / s, cy / s)
end

-- How many frame levels below a frame that does not contain the cursor are
-- still searched: text often overflows its parent (quest tracker lines).
local MAX_OUTSIDE = 2

-- Collects visible FontStrings under the cursor below frame (depth-first,
-- topmost children first) into out. Inside a scroll frame that contains the
-- cursor nothing is pruned: scroll children rarely have their content's size,
-- so after scrolling the text lies outside its own parents.
local function collect(frame, cx, cy, out, depth, budget, outside, inScroll)
    if budget.n <= 0 or depth > MAX_DEPTH then return end
    budget.n = budget.n - 1
    if forbidden(frame) or not frame:IsVisible() then return end
    outside = outside or 0
    local isScroll = frame:GetObjectType() == "ScrollFrame"
    local w = frame:GetWidth()
    local skipChildren = false
    if w and not Hit.IsSecret(w) and w > 0 and not cursorIn(frame, cx, cy) then
        -- Children of clipping frames cannot show outside them.
        if isScroll or (frame.DoesClipChildren and frame:DoesClipChildren()) then
            return
        end
        if not inScroll then
            if outside >= MAX_OUTSIDE then
                skipChildren = true
            else
                outside = outside + 1
            end
        end
    elseif isScroll then
        inScroll = true
    end
    if not skipChildren then
        local children = { frame:GetChildren() }
        for i = #children, 1, -1 do
            collect(children[i], cx, cy, out, depth + 1, budget, outside, inScroll)
        end
    end
    local regions = { frame:GetRegions() }
    for i = #regions, 1, -1 do
        local r = regions[i]
        if r.GetObjectType and r:GetObjectType() == "FontString" and not forbidden(r)
            and r:IsVisible() and cursorIn(r, cx, cy) then
            out[#out + 1] = r
        end
    end
end

-- Every visible FontString under the cursor below UIParent, ignoring frame
-- bounds. Slow; only for WowDict.Debug().
function Sources.AllFontStringsAt(cx, cy)
    local out = {}
    local budget = 20000
    local function walk(f)
        budget = budget - 1
        if budget <= 0 or forbidden(f) or not f:IsVisible() then return end
        for _, c in ipairs({ f:GetChildren() }) do walk(c) end
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and not forbidden(r)
                and r:IsVisible() and cursorIn(r, cx, cy) then
                out[#out + 1] = r
            end
        end
    end
    walk(UIParent)
    return out
end

local function mouseFoci()
    if GetMouseFoci then
        return GetMouseFoci() or {}
    elseif GetMouseFocus then
        return { GetMouseFocus() }
    end
    return {}
end
Sources.MouseFoci = mouseFoci

local function hitFrame(frame, cx, cy, kind)
    local found = {}
    collect(frame, cx, cy, found, 0, { n = MAX_NODES })
    for _, fs in ipairs(found) do
        local hit = Hit.FromFontString(fs, cx, cy)
        if hit then
            hit.source = kind or Sources.Classify(fs:GetParent())
            return hit
        end
    end
    return nil
end

-- enabled: table source -> bool. Returns hit or nil.
function Sources.FindAt(cx, cy, enabled)
    enabled = enabled or {}
    -- 1. Tooltips are not mouse enabled, so test them by geometry.
    for _, name in ipairs(Sources.TOOLTIPS) do
        local tip = _G[name]
        if tip and not forbidden(tip) and tip:IsVisible() and cursorIn(tip, cx, cy) then
            local kind = name == "WowDictReader" and "reader" or "tooltip"
            if enabled[kind] ~= false then
                local hit = hitFrame(tip, cx, cy, kind)
                if hit then return hit end
            end
        end
    end

    -- 2. Frames under the cursor (and a couple of parents, whose regions may
    -- hold the text while a child button has the mouse).
    local seen = {}
    local overWorld = false
    local foci = mouseFoci()
    for _, focus in ipairs(foci) do
        if focus == WorldFrame then
            overWorld = true
        elseif focus and not forbidden(focus) then
            local f = focus
            for _ = 1, 3 do
                if not f or seen[f] or f == UIParent or forbidden(f) then break end
                seen[f] = true
                local kind = Sources.Classify(f)
                if enabled[kind] ~= false then
                    local hit = hitFrame(f, cx, cy, kind)
                    if hit then return hit end
                end
                f = f:GetParent()
            end
        end
    end
    if #foci == 0 then overWorld = true end

    -- 3. Nameplates (not mouse enabled; enemy plates may be forbidden).
    if overWorld and enabled.nameplate ~= false and C_NamePlate and C_NamePlate.GetNamePlates then
        local ok, plates = pcall(C_NamePlate.GetNamePlates)
        if ok and plates then
            for _, plate in ipairs(plates) do
                if not forbidden(plate) and plate:IsVisible() and cursorIn(plate, cx, cy) then
                    local hit = hitFrame(plate, cx, cy, "nameplate")
                    if hit then return hit end
                end
            end
        end
    end

    -- 4. Nothing found through the mouse focus (the gamepad UI may not report
    -- one, and frames without mouse input have none): scan by geometry.
    do
        local hit = Sources.ScanTopLevel(cx, cy, enabled, seen)
        if hit then return hit end
    end
    return nil
end

local STRATA = {
    BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5,
    FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8,
}
local SKIP = { WowDictPopup = true, WowDictHighlight = true }

function Sources.ScanTopLevel(cx, cy, enabled, seen)
    local top = {}
    for _, f in ipairs({ UIParent:GetChildren() }) do
        if not (seen and seen[f]) and not forbidden(f) and f:IsVisible() then
            local name = safeName(f)
            if not (name and SKIP[name]) then
                top[#top + 1] = f
            end
        end
    end
    -- Frames containing the cursor first, then by strata and level; the
    -- others are still searched because their text may overflow them.
    local function rank(f)
        local s = f.GetFrameStrata and STRATA[f:GetFrameStrata()] or 3
        local l = f.GetFrameLevel and f:GetFrameLevel() or 0
        return (cursorIn(f, cx, cy) and 1e7 or 0) + s * 100000 + (tonumber(l) or 0)
    end
    table.sort(top, function(a, b) return rank(a) > rank(b) end)
    for _, f in ipairs(top) do
        local kind = Sources.Classify(f)
        if enabled[kind] ~= false then
            local hit = hitFrame(f, cx, cy, kind)
            if hit then return hit end
        end
    end
    return nil
end

-- All visible text of a frame tree (for pinning focused gamepad elements).
function Sources.CollectText(frame)
    if not frame or forbidden(frame) then return nil end
    local parts = {}
    local budget = MAX_NODES
    local function walk(f, depth)
        budget = budget - 1
        if budget <= 0 or depth > MAX_DEPTH or forbidden(f) or not f:IsVisible() then return end
        local regions = { f:GetRegions() }
        for _, r in ipairs(regions) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and not forbidden(r) and r:IsVisible() then
                local t = r:GetText()
                if type(t) == "string" and not Hit.IsSecret(t) and t ~= "" then
                    parts[#parts + 1] = Hit.StripEscapes(t)
                end
            end
        end
        for _, c in ipairs({ f:GetChildren() }) do walk(c, depth + 1) end
    end
    walk(frame, 0)
    if #parts == 0 then return nil end
    return table.concat(parts, "\n")
end

-- Plain text of a tooltip's lines (left and right columns separately).
function Sources.TooltipLines(tip)
    local out = {}
    if not tip or forbidden(tip) or not tip:IsShown() then return out end
    local name = safeName(tip)
    if not name or not tip.NumLines then return out end
    for i = 1, tip:NumLines() do
        for _, side in ipairs({ "TextLeft", "TextRight" }) do
            local fs = _G[name .. side .. i]
            if fs and fs:IsShown() then
                local t = fs:GetText()
                if type(t) == "string" and not Hit.IsSecret(t) and t ~= "" then
                    out[#out + 1] = Hit.StripEscapes(t)
                end
            end
        end
    end
    return out
end

-- Text of a tooltip's lines, left and right columns.
function Sources.TooltipText(tip)
    if not tip or forbidden(tip) or not tip:IsShown() then return nil end
    local name = safeName(tip)
    if not name or not tip.NumLines then return Sources.CollectText(tip) end
    local lines = {}
    for i = 1, tip:NumLines() do
        local l, r = _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]
        local parts = {}
        for _, fs in ipairs({ l, r }) do
            if fs and fs:IsShown() then
                local t = fs:GetText()
                if type(t) == "string" and not Hit.IsSecret(t) and t ~= "" then
                    parts[#parts + 1] = Hit.StripEscapes(t)
                end
            end
        end
        if #parts > 0 then lines[#lines + 1] = table.concat(parts, "  ") end
    end
    if #lines == 0 then return nil end
    return table.concat(lines, "\n")
end

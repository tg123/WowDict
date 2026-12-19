local _, ns = ...

-- Dictionary packs: load-on-demand addons that declare in their TOC
--   ## X-WowDict-Pack: general | names
--   ## X-WowDict-Source: enUS     (language of the game text)
--   ## X-WowDict-Target: zhCN     (language of the translations)
--   ## X-WowDict-Priority: 10     (lower is consulted and shown first)
--   ## X-WowDict-Levels: 10       (optional: entries carry difficulty 1..N)
--   ## X-WowDict-Credit: ECDICT   (name of the data source, shown in settings)
--   ## X-WowDict-License: MIT
-- Pack data files hand their data over through Blizzard's EventRegistry, so
-- WowDict needs no global of its own:
--   EventRegistry:TriggerEvent("WowDict.Pack", addonName, bucket, text)
--   EventRegistry:TriggerEvent("WowDict.Glossary", addonName, { key = text, ... })
local Packs = {}
ns.Packs = Packs

local registry = {} -- id -> pack

-- A pack's Source/Target is a locale, a comma list ("esES,esMX") or "*".
local function matches(declared, wanted)
    if declared == nil then return false end
    return declared == "*" or ("," .. declared .. ","):find("," .. wanted .. ",", 1, true) ~= nil
end
Packs.Matches = matches
local active = {}   -- packs for the current source/target, by priority

local function api(name)
    return (C_AddOns and C_AddOns[name]) or _G[name]
end

local function newPack(id)
    local p = registry[id]
    if not p then
        p = { id = id, kind = "general", priority = 50, buckets = {}, glossary = {} }
        registry[id] = p
    end
    return p
end

function Packs.Register(info)
    local p = newPack(info.id)
    for k, v in pairs(info) do p[k] = v end
    return p
end

-- Returns a function storing buckets for pack id (used by the event handler and tests).
function ns.Pack(id)
    local p = newPack(id)
    return function(bucket, text)
        p.buckets[bucket] = "\n" .. text
        p.loaded = true
        if ns.Dict then ns.Dict.ClearCache() end
    end
end

-- terms is either { key = text } for one language pair, or a multilingual
-- concept list { { enUS = "aggro | explanation", zhCN = "仇恨, OT | 解释" }, ... }
-- that is projected onto the active source -> target pair.
function ns.AddGlossary(id, terms)
    local p = newPack(id)
    if terms[1] then
        p.concepts = terms
    else
        for k, v in pairs(terms) do p.glossary[k] = v end
    end
    p.loaded = true
    if ns.Dict then ns.Dict.ClearCache() end
end

-- Regional variants share a language's text when they have none of their own.
local GLOSSARY_FALLBACK = { esMX = "esES", esES = "esMX" }

local function conceptSide(c, locale)
    local s = c[locale] or c[GLOSSARY_FALLBACK[locale] or ""]
    if not s then return nil end
    local terms, gloss = s:match("^(.-)%s*|%s*(.-)%s*$")
    if not terms then terms, gloss = s, "" end
    local list = {}
    for t in terms:gmatch("[^,]+") do
        t = t:match("^%s*(.-)%s*$")
        if t ~= "" then list[#list + 1] = t end
    end
    return list, gloss
end

-- Source-language term -> "target terms — explanation".
function Packs.ProjectGlossary(concepts, source, target)
    local out = {}
    local lower = ns.Text and ns.Text.Lower or string.lower
    for _, c in ipairs(concepts) do
        local keys = conceptSide(c, source)
        local words, gloss = conceptSide(c, target)
        if keys and gloss then
            local text = gloss
            if source ~= target and #words > 0 then
                text = table.concat(words, " / ") .. (gloss ~= "" and (" — " .. gloss) or "")
            end
            if text ~= "" then
                for _, k in ipairs(keys) do
                    k = lower(k):gsub("%s+", " ")
                    if out[k] == nil then out[k] = text end
                end
            end
        end
    end
    return out
end

-- Finds installed packs from addon metadata.
function Packs.Discover()
    local num, meta, info = api("GetNumAddOns"), api("GetAddOnMetadata"), api("GetAddOnInfo")
    if not (num and meta and info) then return end
    for i = 1, num() do
        local kind = meta(i, "X-WowDict-Pack")
        if kind and kind ~= "" then
            -- Packs disabled in the AddOns list (or missing a dependency) are
            -- not offered: they could not be loaded.
            local name, _, _, loadable, reason = info(i)
            if loadable or reason == "DEMAND_LOADED" then
                Packs.Register({
                    id = name, kind = kind,
                    source = meta(i, "X-WowDict-Source"), target = meta(i, "X-WowDict-Target"),
                    priority = tonumber(meta(i, "X-WowDict-Priority")) or 50,
                    levels = tonumber(meta(i, "X-WowDict-Levels")),
                    credit = meta(i, "X-WowDict-Credit"),
                    license = meta(i, "X-WowDict-License"),
                    installed = true,
                })
            end
        end
    end
end

function Packs.All()
    local list = {}
    for _, p in pairs(registry) do list[#list + 1] = p end
    table.sort(list, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        return a.id < b.id
    end)
    return list
end

-- Target languages available for a source language: targets of its own
-- packs, plus every WoW names language when a WoW index exists for it.
function Packs.Targets(source)
    local seen, out = {}, {}
    local function add(t)
        if t and t ~= "*" and t ~= source and not seen[t] then
            seen[t] = true
            out[#out + 1] = t
        end
    end
    local hasIndex = false
    for _, p in ipairs(Packs.All()) do
        if p.source ~= "*" and matches(p.source, source) then
            for t in (p.target or ""):gmatch("[^,]+") do add(t) end
            hasIndex = hasIndex or p.kind == "wow-index"
        end
    end
    if hasIndex then
        for _, p in ipairs(Packs.All()) do
            if p.kind == "wow-names" then add(p.target) end
        end
    end
    table.sort(out)
    return out
end

-- Loads every enabled pack for source -> target ("*" in a pack's TOC matches
-- any language). disabled: id -> true.
-- Returns the active list and a table of id -> failure reason.
function Packs.Activate(source, target, disabled)
    local load = api("LoadAddOn")
    local failed = {}
    active = {}
    for _, p in ipairs(Packs.All()) do
        if matches(p.source, source) and matches(p.target, target) and not (disabled and disabled[p.id]) then
            if not p.loaded and p.installed and load then
                local ok, reason = load(p.id)
                if not ok and not p.loaded then failed[p.id] = reason or "UNKNOWN" end
            end
            if p.loaded then
                if p.concepts then
                    p.glossary = Packs.ProjectGlossary(p.concepts, source, target)
                    -- Japanese has no glossary translations, but can label known source terms.
                    p.sourceGlossary = target == "jaJP" and Packs.ProjectGlossary(p.concepts, source, source) or nil
                end
                active[#active + 1] = p
            end
        end
    end
    if ns.Dict then ns.Dict.ClearCache() end
    return active, failed
end

-- Packs serving source -> target (enabled or not), for the settings list.
function Packs.ForPair(source, target)
    local out = {}
    for _, p in ipairs(Packs.All()) do
        if matches(p.source, source) and matches(p.target, target) then
            out[#out + 1] = p
        end
    end
    return out
end

function Packs.Active()
    return active
end

-- Pack addons load after WowDict (they depend on it), so these are registered
-- before any pack data arrives.
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("WowDict.Pack", function(_, id, bucket, text)
        ns.Pack(id)(bucket, text)
    end, Packs)
    EventRegistry:RegisterCallback("WowDict.Glossary", function(_, id, terms)
        ns.AddGlossary(id, terms)
    end, Packs)
end

function Packs.Reset()
    registry, active = {}, {}
end

local _, ns = ...

-- Dictionary packs: load-on-demand addons that declare in their TOC
--   ## X-WowDict-Pack: general | names
--   ## X-WowDict-Source: enUS     (language of the game text)
--   ## X-WowDict-Target: zhCN     (language of the translations)
--   ## X-WowDict-Priority: 10     (lower is consulted and shown first)
--   ## X-WowDict-Levels: 10       (optional: entries carry difficulty 1..N)
-- Data files call WowDict.Pack(...) / WowDict.AddGlossary(..., table).
local Packs = {}
ns.Packs = Packs

local registry = {} -- id -> pack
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

-- Called by pack data files: local B = WowDict.Pack(...)
function ns.Pack(id)
    local p = newPack(id)
    return function(bucket, text)
        p.buckets[bucket] = "\n" .. text
        p.loaded = true
        if ns.Dict then ns.Dict.ClearCache() end
    end
end

function ns.AddGlossary(id, terms)
    local p = newPack(id)
    for k, v in pairs(terms) do p.glossary[k] = v end
    p.loaded = true
    if ns.Dict then ns.Dict.ClearCache() end
end

-- Finds installed packs from addon metadata.
function Packs.Discover()
    local num, meta, info = api("GetNumAddOns"), api("GetAddOnMetadata"), api("GetAddOnInfo")
    if not (num and meta and info) then return end
    for i = 1, num() do
        local kind = meta(i, "X-WowDict-Pack")
        if kind and kind ~= "" then
            local name = info(i)
            Packs.Register({
                id = name, kind = kind,
                source = meta(i, "X-WowDict-Source"), target = meta(i, "X-WowDict-Target"),
                priority = tonumber(meta(i, "X-WowDict-Priority")) or 50,
                levels = tonumber(meta(i, "X-WowDict-Levels")),
                installed = true,
            })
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

-- Target languages available for a source language.
function Packs.Targets(source)
    local seen, out = {}, {}
    for _, p in ipairs(Packs.All()) do
        if p.source == source and p.target and not seen[p.target] then
            seen[p.target] = true
            out[#out + 1] = p.target
        end
    end
    return out
end

-- Loads every enabled pack for source -> target. disabled: id -> true.
-- Returns the active list and a table of id -> failure reason.
function Packs.Activate(source, target, disabled)
    local load = api("LoadAddOn")
    local failed = {}
    active = {}
    for _, p in ipairs(Packs.All()) do
        if p.source == source and p.target == target and not (disabled and disabled[p.id]) then
            if not p.loaded and p.installed and load then
                local ok, reason = load(p.id)
                if not ok and not p.loaded then failed[p.id] = reason or "UNKNOWN" end
            end
            if p.loaded then active[#active + 1] = p end
        end
    end
    if ns.Dict then ns.Dict.ClearCache() end
    return active, failed
end

-- Packs for a source language (enabled or not), for the settings list.
function Packs.ForSource(source)
    local out = {}
    for _, p in ipairs(Packs.All()) do
        if p.source == source then out[#out + 1] = p end
    end
    return out
end

function Packs.Active()
    return active
end

function Packs.Reset()
    registry, active = {}, {}
end

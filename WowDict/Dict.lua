local _, ns = ...

-- Lookups across the active dictionary packs (see Packs.lua). Each key's
-- result merges every pack:
--   { key, lemma, phonetic, defs = {..},          -- general packs
--     official, officialKind, wowWord, coined,     -- names packs
--     wow }                                        -- glossaries
local Lemma, Packs = ns.Lemma, ns.Packs
local Dict = {}
ns.Dict = Dict

local MAX_PHRASE = 4
local CACHE_LIMIT = 4000
local MIN_PART = 3

local cache, cacheSize = {}, 0
local source = "enUS"

function Dict.ClearCache()
    cache, cacheSize = {}, 0
end

function Dict.SetSource(locale)
    source = locale or "enUS"
    Dict.ClearCache()
end

local function lemma()
    return Lemma.For(source)
end

local function bucketKey(key)
    if #key >= 2 then return key:sub(1, 2) end
    return key .. " "
end

local function rawLine(pack, key)
    local bucket = pack.buckets[bucketKey(key)]
    if not bucket then return nil end
    local s = bucket:find("\n" .. key .. "\t", 1, true)
    if not s then return nil end
    local e = bucket:find("\n", s + 1, true)
    return bucket:sub(s + #key + 2, (e or 0) - 1)
end

local function split(str)
    local out, start = {}, 1
    while true do
        local i = str:find("\t", start, true)
        if not i then
            out[#out + 1] = str:sub(start)
            return out
        end
        out[#out + 1] = str:sub(start, i - 1)
        start = i + 1
    end
end

local function mergeGeneral(entry, pack, key)
    if #entry.defs > 0 then return end
    local line = rawLine(pack, key)
    if line and line:sub(1, 1) == "@" then
        entry.lemma = line:sub(2)
        line = rawLine(pack, entry.lemma)
    end
    if not line then return end
    local parts = split(line)
    local first = 1
    -- Optional difficulty level before the phonetic (1 common .. 10 rare).
    if parts[1] and parts[1]:find("^%d+$") then
        entry.level = entry.level or tonumber(parts[1])
        first = 2
    end
    entry.phonetic = entry.phonetic or (parts[first] ~= "" and parts[first] or nil)
    for i = first + 1, #parts do
        if parts[i] ~= "" then entry.defs[#entry.defs + 1] = parts[i] end
    end
end

local function mergeNames(entry, pack, key)
    if entry.official or entry.wowWord then return end
    local line = rawLine(pack, key)
    if not line then return end
    local p = split(line)
    if p[2] == "w" then
        entry.wowWord = p[1]
    else
        entry.official, entry.officialKind = p[1], p[2]
        if p[4] and p[4] ~= "" then entry.wowWord = p[4] end
    end
    if p[3] == "w" then entry.coined = true end
end

local function hasContent(e)
    return #e.defs > 0 or e.official or e.wowWord or e.wow
end

local function getUncached(key)
    local entry = { key = key, defs = {} }
    for _, pack in ipairs(Packs.Active()) do
        if not entry.wow and pack.glossary[key] then entry.wow = pack.glossary[key] end
        if pack.kind == "names" then
            mergeNames(entry, pack, key)
        else
            mergeGeneral(entry, pack, key)
        end
    end
    return hasContent(entry) and entry or nil
end

-- Merged entry for an exact normalized key.
function Dict.Get(key)
    if not key or key == "" then return nil end
    local hit = cache[key]
    if hit == nil then
        hit = getUncached(key) or false
        if cacheSize >= CACHE_LIMIT then cache, cacheSize = {}, 0 end
        cache[key] = hit
        cacheSize = cacheSize + 1
    end
    return hit or nil
end

-- Looks up one word token, trying lemmas and hyphen parts.
function Dict.LookupWord(token)
    local L = lemma()
    local w = L.Normalize(token)
    if not w then return nil end
    for _, c in ipairs(L.Candidates(w)) do
        local e = Dict.Get(c)
        if e then
            if c ~= w then e = setmetatable({ form = w }, { __index = e }) end
            return e
        end
    end
    if w:find("-", 1, true) then
        for part in w:gmatch("[^%-]+") do
            local e = Dict.LookupWord(part)
            if e then return e end
        end
    end
    return nil
end

local function phraseKey(words, i, j)
    local L = lemma()
    local parts = {}
    for k = i, j do
        local w = L.Normalize(words[k])
        if not w then return nil end
        parts[#parts + 1] = w
    end
    return table.concat(parts, " ")
end
Dict.PhraseKey = phraseKey

-- WoW names are often two words glued together (Nightsaber, Thistlefur).
-- Splits an unknown word into two known parts, preferring the most balanced
-- split. Returns { key = "thistle + fur", compound = true, parts = {{w, e}, {w, e}} }.
function Dict.LookupCompound(token)
    local w = lemma().Normalize(token)
    if not w or #w < MIN_PART * 2 or not w:find("^%a+$") then return nil end
    local best, bestScore
    for cut = #w - MIN_PART, MIN_PART, -1 do
        local head, tail = w:sub(1, cut), w:sub(cut + 1)
        local score = math.min(#head, #tail)
        if not bestScore or score > bestScore then
            local h = Dict.Get(head)
            if h then
                local t = Dict.LookupWord(tail)
                if t then best, bestScore = { { head, h }, { tail, t } }, score end
            end
        end
    end
    if not best then return nil end
    return { key = best[1][1] .. " + " .. best[2][1], compound = true, defs = {}, parts = best }
end

-- words: tokens on the line; index: token under the cursor.
-- Returns entry, firstIndex, lastIndex of the matched span.
function Dict.LookupAt(words, index)
    local n = #words
    for len = math.min(MAX_PHRASE, n), 2, -1 do
        for i = math.max(1, index - len + 1), math.min(index, n - len + 1) do
            local key = phraseKey(words, i, i + len - 1)
            local e = key and Dict.Get(key)
            if e then return e, i, i + len - 1 end
        end
    end
    local e = Dict.LookupWord(words[index]) or Dict.LookupCompound(words[index])
    if e then return e, index, index end
    return nil
end

-- Whole-text lookup for names (items, spells, zones, NPCs), e.g. "Molten Core".
function Dict.LookupPhrase(text)
    if type(text) ~= "string" then return nil end
    local words = {}
    for _, t in ipairs(ns.Hit.Tokenize(text)) do words[#words + 1] = t.text end
    if #words < 2 or #words > 10 then return nil end
    local key = phraseKey(words, 1, #words)
    return key and Dict.Get(key)
end

-- True when the entry should be shown with the user's difficulty setting:
-- WoW names/words always pass; general words need level >= minLevel.
function Dict.PassesLevel(entry, minLevel)
    if not entry then return false end
    if not minLevel or minLevel <= 1 then return true end
    if entry.compound or entry.official or entry.wowWord or entry.wow or entry.coined then return true end
    return (entry.level or 10) >= minLevel
end

-- True when any pack is active.
function Dict.IsLoaded()
    return #Packs.Active() > 0
end

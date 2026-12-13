local ADDON, ns = ...

-- Dictionary lookups. The big ECDICT data lives in the LoadOnDemand addon
-- WowDict_Data, which registers one string per two-letter bucket through
-- WowDict.AddBucket. A lookup is a plain string.find for "\nkey\t".
local Lemma = ns.Lemma
local Dict = {}
ns.Dict = Dict

local DATA_ADDON = ADDON .. "_Data"
local MAX_PHRASE = 4
local CACHE_LIMIT = 4000

local buckets = {}
local cache, cacheSize = {}, 0
local loadState -- nil = not tried, true = loaded, string = error reason

local function bucketKey(key)
    if #key >= 2 then return key:sub(1, 2) end
    return key .. " "
end

function ns.AddBucket(name, text)
    buckets[name] = "\n" .. text
    cache, cacheSize = {}, 0
end

function Dict.Reset()
    buckets, cache, cacheSize, loadState = {}, {}, 0, nil
end

function Dict.IsLoaded()
    return loadState == true
end

local function loadAddOn(name)
    local f = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
    if not f then return false, "NO_API" end
    return f(name)
end

-- Loads WowDict_Data if needed. Returns true, or false and a reason.
function Dict.Load()
    if loadState == true then return true end
    if next(buckets) then
        loadState = true
        return true
    end
    if loadState then return false, loadState end
    local ok, reason = loadAddOn(DATA_ADDON)
    if ok or next(buckets) then
        loadState = true
        return true
    end
    loadState = reason or "UNKNOWN"
    return false, loadState
end

local function rawLine(key)
    local bucket = buckets[bucketKey(key)]
    if not bucket then return nil end
    local s = bucket:find("\n" .. key .. "\t", 1, true)
    if not s then return nil end
    local e = bucket:find("\n", s + 1, true)
    return bucket:sub(s + #key + 2, (e or 0) - 1)
end

local function split(str, sep)
    local out = {}
    local start = 1
    while true do
        local i = str:find(sep, start, true)
        if not i then
            out[#out + 1] = str:sub(start)
            return out
        end
        out[#out + 1] = str:sub(start, i - 1)
        start = i + #sep
    end
end

-- Entry for an exact (lowercase) key, following irregular-form redirects.
-- { key, phonetic, defs = {..}, wow = "glossary text" | nil }
local function getUncached(key)
    local glossary = ns.Glossary and ns.Glossary[key]
    local line = rawLine(key)
    local redirect
    if line and line:sub(1, 1) == "@" then
        redirect = line:sub(2)
        line = rawLine(redirect)
    end
    if not line and not glossary then return nil end
    local entry = { key = redirect or key, from = redirect and key or nil, defs = {}, wow = glossary }
    if line then
        local parts = split(line, "\t")
        entry.phonetic = parts[1] ~= "" and parts[1] or nil
        for i = 2, #parts do
            if parts[i] ~= "" then entry.defs[#entry.defs + 1] = parts[i] end
        end
    end
    return entry
end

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
    local w = Lemma.Normalize(token)
    if not w then return nil end
    for _, c in ipairs(Lemma.Candidates(w)) do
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
    local parts = {}
    for k = i, j do
        local w = Lemma.Normalize(words[k])
        if not w then return nil end
        parts[#parts + 1] = w
    end
    return table.concat(parts, " ")
end

-- words: array of word tokens on the line; index: token under the cursor.
-- Returns entry, firstIndex, lastIndex (the phrase span that matched).
function Dict.LookupAt(words, index)
    local n = #words
    for len = math.min(MAX_PHRASE, n), 2, -1 do
        for i = math.max(1, index - len + 1), math.min(index, n - len + 1) do
            local key = phraseKey(words, i, i + len - 1)
            local e = key and Dict.Get(key)
            if e then return e, i, i + len - 1 end
        end
    end
    local e = Dict.LookupWord(words[index])
    if e then return e, index, index end
    e = Dict.LookupCompound(words[index])
    if e then return e, index, index end
    return nil
end

-- Whole-text lookup for names (items, spells, zones, NPCs), e.g. "Molten Core".
function Dict.LookupPhrase(text)
    if type(text) ~= "string" then return nil end
    local words = {}
    for w in text:gmatch("[%w'\128-\255%-]+") do words[#words + 1] = w end
    if #words < 2 or #words > 6 then return nil end
    local key = phraseKey(words, 1, #words)
    return key and Dict.Get(key)
end

local MIN_PART = 3

-- WoW names are often two words glued together (Nightsaber, Thistlefur,
-- Shadowfang). Splits an unknown word into two known parts, preferring the
-- most balanced split ("nightsaber" -> night + saber, not nights + aber).
-- Returns a synthetic entry
-- { key = "night + saber", compound = true, parts = { {word, entry}, {word, entry} } }.
function Dict.LookupCompound(token)
    local w = Lemma.Normalize(token)
    if not w or #w < MIN_PART * 2 or not w:find("^%a+$") then return nil end
    local best, bestScore
    for cut = #w - MIN_PART, MIN_PART, -1 do
        local head, tail = w:sub(1, cut), w:sub(cut + 1)
        local score = math.min(#head, #tail)
        if not bestScore or score > bestScore then
            local h = Dict.Get(head)
            if h and #h.defs + (h.wow and 1 or 0) > 0 then
                local t = Dict.LookupWord(tail)
                if t then
                    best, bestScore = { { head, h }, { tail, t } }, score
                end
            end
        end
    end
    if not best then return nil end
    return { key = best[1][1] .. " + " .. best[2][1], compound = true, defs = {}, parts = best }
end

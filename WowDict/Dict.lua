local _, ns = ...

-- Lookups across the active dictionary packs (see Packs.lua). Each key's
-- result merges every pack:
--   { key, lemma, phonetic, defs = {..},          -- general packs
--     official, officialKind, wowWord, coined,     -- names packs
--     wow, untranslatedWow, knownWow }            -- glossaries and untranslated WoW terms
-- knownWow (Japanese only): a recognized WoW term, even when it has general defs.
local Lemma, Packs = ns.Lemma, ns.Packs
local Dict = {}
ns.Dict = Dict

local MAX_PHRASE = 4
local CACHE_LIMIT = 4000
local MIN_PART = 3

local cache, cacheSize = {}, 0
local FILTERED = {} -- cache marker: known word hidden by difficulty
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

-- Minimum difficulty level per pack id (packs with X-WowDict-Levels).
local levelFor = function() return 1 end
-- True while Dict.GetUnfiltered/LookupWordUnfiltered run.
local unfiltered = false

function Dict.SetLevelProvider(fn)
    levelFor = fn
    Dict.ClearCache()
end

-- Merges a general pack's line. Returns true when the word exists but is
-- below the pack's difficulty setting.
local function mergeGeneral(entry, pack, key)
    if #entry.defs > 0 then return end
    local line = rawLine(pack, key)
    local lemmaKey
    if line and line:sub(1, 1) == "@" then
        lemmaKey = line:sub(2)
        line = rawLine(pack, lemmaKey)
    end
    if not line then return end
    local parts = split(line)
    local first = 1
    local level
    -- Optional difficulty level before the phonetic (1 common .. 10 rare).
    if parts[1] and parts[1]:find("^%d+$") then
        level = tonumber(parts[1])
        first = 2
    end
    if level and level < (levelFor(pack.id) or 1) then return true end
    entry.lemma = entry.lemma or lemmaKey
    entry.level = entry.level or level
    entry.phonetic = entry.phonetic or (parts[first] ~= "" and parts[first] or nil)
    for i = first + 1, #parts do
        if parts[i] ~= "" then entry.defs[#entry.defs + 1] = parts[i] end
    end
end

-- Learned-word column in wow-index lines, per target language.
local LEARN_COL = { zhCN = 3, zhTW = 4, koKR = 5 }
local target = "zhCN"

function Dict.SetTarget(locale)
    target = locale or "zhCN"
    Dict.ClearCache()
end

-- wow-index line: ids \t flag \t learned zhCN \t learned zhTW \t learned koKR
-- The name is looked up per ID in the target language's wow-names packs.
local function mergeIndex(entry, pack, key)
    if entry.official or entry.wowWord then return end
    local line = rawLine(pack, key)
    if not line then return end
    local p = split(line)
    for id in (p[1] or ""):gmatch("[^,]+") do
        for _, np in ipairs(Packs.Active()) do
            if np.kind == "wow-names" then
                local name = rawLine(np, id)
                if name then
                    entry.official, entry.officialKind = name, id:sub(1, 1)
                    break
                end
            end
        end
        if entry.official then break end
    end
    local learned = p[LEARN_COL[target] or 0]
    if learned and learned ~= "" and learned ~= entry.official then entry.wowWord = learned end
    if p[2] == "w" then entry.coined = true end
    return true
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
    local filtered, knownWow = false, false
    for _, pack in ipairs(Packs.Active()) do
        if not entry.wow and pack.glossary[key] then entry.wow = pack.glossary[key] end
        if pack.sourceGlossary and pack.sourceGlossary[key] then knownWow = true end
        local kind = pack.kind
        if kind == "names" then
            mergeNames(entry, pack, key)
        elseif kind == "wow-index" then
            if mergeIndex(entry, pack, key) then knownWow = true end
        elseif kind == "general" then
            if mergeGeneral(entry, pack, key) then filtered = true end
        end
        -- reverse, wow-names and glossary packs are not keyed by source words.
    end
    if not hasContent(entry) then
        if filtered then return FILTERED end
        if target ~= "jaJP" or not knownWow then return nil end
        entry.untranslatedWow = true
    end
    if target == "jaJP" and knownWow then entry.knownWow = true end
    if filtered then entry.generalFiltered = true end
    return entry
end

-- Merged entry for an exact normalized key. Returns nil, true when the word
-- exists only below the difficulty setting of its dictionaries.
function Dict.Get(key)
    if not key or key == "" then return nil end
    -- Unfiltered results bypass the cache, which holds filtered ones.
    if unfiltered then
        local entry = getUncached(key)
        if entry == FILTERED then return nil, true end
        return entry
    end
    local hit = cache[key]
    if hit == nil then
        hit = getUncached(key) or false
        if cacheSize >= CACHE_LIMIT then cache, cacheSize = {}, 0 end
        cache[key] = hit
        cacheSize = cacheSize + 1
    end
    if hit == FILTERED then return nil, true end
    return hit or nil
end

-- Runs fn(arg) with difficulty ignored and the cache bypassed.
local function withoutDifficulty(fn, arg)
    local savedLevel, savedFlag = levelFor, unfiltered
    levelFor = function() return 1 end
    unfiltered = true
    local ok, e = pcall(fn, arg)
    levelFor, unfiltered = savedLevel, savedFlag
    if ok then return e end
    return nil
end

-- Like Dict.Get, but also returns words and meanings hidden by difficulty
-- (for words the user chose: the dictionary window and the word list).
function Dict.GetUnfiltered(key)
    local e, filtered = Dict.Get(key)
    if not filtered and not (e and e.generalFiltered) then return e end
    return withoutDifficulty(Dict.Get, key)
end

-- Looks up one word token, trying lemmas and hyphen parts.
-- Returns entry, or nil and whether a match was hidden by difficulty.
function Dict.LookupWord(token)
    local L = lemma()
    local w = L.Normalize(token)
    if not w then return nil end
    local filtered, untranslated = false, nil
    for _, c in ipairs(L.Candidates(w)) do
        local e, f = Dict.Get(c)
        if e then
            if c ~= w then
                -- A marked inflection (wolves) keeps WoW recognition and its coinage flag on its translated lemma.
                e = setmetatable({ form = w, knownWow = untranslated and true or nil,
                    coined = untranslated and untranslated.coined or nil }, { __index = e })
            end
            if not e.untranslatedWow then return e end
            untranslated = untranslated or e
        end
        filtered = filtered or f
    end
    if filtered then return nil, true end
    if untranslated then return untranslated end
    if w:find("-", 1, true) then
        for part in w:gmatch("[^%-]+") do
            local e, f = Dict.LookupWord(part)
            if e then return e end
            filtered = filtered or f
        end
    end
    return nil, filtered
end

-- Like Dict.LookupWord (lemmas and hyphen parts), ignoring difficulty.
function Dict.LookupWordUnfiltered(token)
    return withoutDifficulty(Dict.LookupWord, token)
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
-- split. The form is the normalized original word, not the displayed split.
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
    return { key = best[1][1] .. " + " .. best[2][1], form = w, compound = true, defs = {}, parts = best }
end

-- Resolves a word the user selected, including saved compounds.
function Dict.LookupEntryUnfiltered(key)
    local e = Dict.GetUnfiltered(key)
    if not e or e.untranslatedWow then e = Dict.LookupWordUnfiltered(key) or e end
    return e or withoutDifficulty(Dict.LookupCompound, key)
end

-- words: tokens on the line; index: token under the cursor.
-- Returns entry, firstIndex, lastIndex of the matched span; or nil, nil, nil,
-- filtered when the word is known but below the difficulty setting.
-- Japanese: a WoW name without a Japanese translation is only a fallback, so
-- the dictionary meaning of the hovered word wins over the untranslated label.
function Dict.LookupAt(words, index)
    local n = #words
    local filtered, untranslated = false, nil
    for len = math.min(MAX_PHRASE, n), 2, -1 do
        for i = math.max(1, index - len + 1), math.min(index, n - len + 1) do
            local key = phraseKey(words, i, i + len - 1)
            if key then
                local e, f = Dict.Get(key)
                if e then
                    if not e.untranslatedWow then return e, i, i + len - 1 end
                    untranslated = untranslated or { e, i, i + len - 1 }
                end
                filtered = filtered or f
            end
        end
    end
    local e, f = Dict.LookupWord(words[index])
    if e and not e.untranslatedWow then return e, index, index end
    if untranslated then return untranslated[1], untranslated[2], untranslated[3] end
    if e then return e, index, index end
    if f then return nil, nil, nil, true end
    e = Dict.LookupCompound(words[index])
    if e then return e, index, index end
    return nil, nil, nil, filtered
end

-- Chinese segmentation at hover time: the longest dictionary word (up to 8
-- characters) containing character index of chars ({ {ch=}, ... }).
-- Returns entry, first, last (character indexes); or nil, nil, nil, filtered.
-- A word hidden by difficulty still counts as the longest match: shorter
-- spans inside it (often rarer single characters) only show WoW names or
-- slang, never plain dictionary meanings.
function Dict.LookupCJK(chars, index)
    local n = #chars
    local filtered, untranslated = false, nil
    for len = math.min(8, n), 1, -1 do
        for i = math.max(1, index - len + 1), math.min(index, n - len + 1) do
            local parts = {}
            for k = i, i + len - 1 do parts[#parts + 1] = chars[k].ch end
            local key = lemma().Normalize(table.concat(parts))
            if key then
                local e, f = Dict.Get(key)
                if e and (not filtered or e.official or e.wowWord or e.wow) then
                    -- Japanese: untranslated WoW names yield to dictionary words (see LookupAt).
                    if not e.untranslatedWow then return e, i, i + len - 1 end
                    untranslated = untranslated or { e, i, i + len - 1 }
                end
                filtered = filtered or f
            end
        end
    end
    if untranslated then return untranslated[1], untranslated[2], untranslated[3] end
    return nil, nil, nil, filtered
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
-- Keys starting with prefix across the active packs, sorted, at most limit.
-- Buckets are sorted by key, so matches are contiguous within a bucket.
function Dict.Suggest(prefix, limit)
    limit = limit or 30
    local L = lemma()
    local p = prefix and L.Normalize(prefix)
    if not p then return {} end
    local seen, out = {}, {}
    for _, pack in ipairs(Packs.Active()) do
        local buckets = {}
        local kind = pack.kind
        if kind ~= "general" and kind ~= "names" and kind ~= "wow-index" then -- luacheck: ignore 542
            -- not keyed by source words
        elseif #p >= 2 then
            buckets[1] = pack.buckets[p:sub(1, 2)]
        else
            for name, b in pairs(pack.buckets) do
                if name:sub(1, 1) == p then buckets[#buckets + 1] = b end
            end
        end
        for _, bucket in ipairs(buckets) do
            local pos = bucket:find("\n" .. p, 1, true)
            local n = 0
            while pos and n < limit do
                local tab = bucket:find("\t", pos + 1, true)
                if not tab then break end
                local key = bucket:sub(pos + 1, tab - 1)
                if key:sub(1, #p) ~= p then break end
                if not seen[key] then
                    seen[key] = true
                    out[#out + 1] = key
                    n = n + 1
                end
                pos = bucket:find("\n", tab, true)
            end
        end
        -- Source glossary keys are suggested but never reverse-searched.
        for _, gloss in ipairs({ pack.glossary, pack.sourceGlossary or {} }) do
            for key in pairs(gloss) do
                if key:sub(1, #p) == p and not seen[key] then
                    seen[key] = true
                    out[#out + 1] = key
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if #a ~= #b and (a:sub(1, #b) == b or b:sub(1, #a) == a) then return #a < #b end
        return a < b
    end)
    while #out > limit do out[#out] = nil end
    return out
end

-- Up to count random keys from the general packs, or from the WoW name packs
-- when names is set. Keys at most two difficulty levels away from level come
-- first; inflected forms that only point to another entry are left out.
function Dict.Random(count, names, level)
    local buckets, ends, total = {}, {}, 0
    for _, pack in ipairs(Packs.Active()) do
        local isNames = pack.kind == "names" or pack.kind == "wow-index"
        if (names and isNames) or (not names and pack.kind == "general") then
            for _, bucket in pairs(pack.buckets) do
                total = total + #bucket
                buckets[#buckets + 1], ends[#ends + 1] = bucket, total
            end
        end
    end
    local near, far, seen = {}, {}, {}
    if total == 0 then return near end
    for _ = 1, count * 10 do
        if #near >= count then break end
        -- Bucket holding a random position in all the text, so every bucket
        -- counts by its size.
        local pos, lo, hi = math.random(total), 1, #buckets
        while lo < hi do
            local mid = math.floor((lo + hi) / 2)
            if ends[mid] < pos then lo = mid + 1 else hi = mid end
        end
        local bucket = buckets[lo]
        local s = bucket:find("\n", pos - (ends[lo] - #bucket), true)
        -- Past the start of the last line: take the first one.
        if not s or s == #bucket then s = 1 end
        local key, line = bucket:match("^\n?([^\t\n]+)\t([^\n]*)", s)
        if key and not seen[key] and line:sub(1, 1) ~= "@" then
            seen[key] = true
            local l = tonumber(line:match("^(%d+)\t"))
            local list = (not level or not l or math.abs(l - level) <= 2) and near or far
            list[#list + 1] = key
        end
    end
    for _, key in ipairs(far) do
        if #near >= count then break end
        near[#near + 1] = key
    end
    return near
end

-- Source key of a WoW ID (e.g. n2671 -> "mechanical squirrel"), from the
-- active wow-index packs. Linear scan; used by reverse lookups only.
local function keyForId(id)
    for _, pack in ipairs(Packs.Active()) do
        if pack.kind == "wow-index" then
            for _, bucket in pairs(pack.buckets) do
                local init = 1
                while true do
                    local pos = bucket:find(id, init, true)
                    if not pos then break end
                    local before = bucket:sub(pos - 1, pos - 1)
                    local after = bucket:sub(pos + #id, pos + #id)
                    if (before == "\t" or before == ",") and (after == "," or after == "\t" or after == "\n") then
                        local ls = pos
                        while ls > 1 and bucket:byte(ls - 1) ~= 10 do ls = ls - 1 end
                        return bucket:match("^[^\t]*", ls)
                    end
                    init = pos + 1
                end
            end
        end
    end
    return nil
end

-- Keys whose translation contains text (substring scan of names, general
-- and glossary packs). Exact translations first. Slow; a fallback.
function Dict.ReverseSearch(text, limit)
    limit = limit or 30
    if type(text) ~= "string" or #text < 2 then return {} end
    local seen, exact, partial = {}, {}, {}
    local function add(key, line)
        if seen[key] then return end
        seen[key] = true
        local first = line:match("^[^\t]*\t([^\t]*)")
        if first == text then exact[#exact + 1] = key else partial[#partial + 1] = key end
    end
    for _, pack in ipairs(Packs.Active()) do
        -- The WoW index is only an identifier for Japanese, not a translation source.
        if pack.kind ~= "reverse" and not (target == "jaJP" and pack.kind == "wow-index") then
            for key, v in pairs(pack.glossary) do
                if v:find(text, 1, true) then add(key, key .. "\t" .. v) end
            end
            for _, bucket in pairs(pack.buckets) do
                local init = 1
                while #exact + #partial < limit * 4 do
                    local pos = bucket:find(text, init, true)
                    if not pos then break end
                    local ls = pos
                    while ls > 1 and bucket:byte(ls - 1) ~= 10 do ls = ls - 1 end
                    local le = bucket:find("\n", pos, true) or (#bucket + 1)
                    local line = bucket:sub(ls, le - 1)
                    local key = line:match("^[^\t]*")
                    -- wow-names lines are keyed by ID; report the source name.
                    if pack.kind == "wow-names" then key = key and keyForId(key) end
                    if key and key ~= "" then add(key, line) end
                    init = le
                end
            end
        end
    end
    local out = {}
    for _, list in ipairs({ exact, partial }) do
        table.sort(list, function(a, b)
            if #a ~= #b then return #a < #b end
            return a < b
        end)
        for _, k in ipairs(list) do
            if #out < limit then out[#out + 1] = k end
        end
    end
    return out
end

-- Translation -> source words (e.g. 你 -> you, 夜刃豹 -> nightsaber):
-- official WoW names with exactly this translation, then reverse packs'
-- exact term, then terms starting with it, then a substring scan.
function Dict.ReverseLookup(text, limit)
    limit = limit or 30
    local out, seen = {}, {}
    local function add(key)
        if key and key ~= "" and not seen[key] and #out < limit then
            seen[key] = true
            out[#out + 1] = key
        end
    end
    if type(text) ~= "string" or text == "" then return out end
    local active = Packs.Active()
    local needle = "\t" .. text .. "\t"
    for _, pack in ipairs(active) do
        for key, v in pairs(pack.glossary) do
            if v == text then add(key) end
        end
        if pack.kind == "wow-names" then
            -- id \t name: exact name -> ID -> source key.
            local exact = "\t" .. text .. "\n"
            for _, bucket in pairs(pack.buckets) do
                local pos = bucket:find(exact, 1, true)
                while pos and #out < limit do
                    local ls = pos
                    while ls > 1 and bucket:byte(ls - 1) ~= 10 do ls = ls - 1 end
                    add(keyForId(bucket:sub(ls, pos - 1)))
                    pos = bucket:find(exact, pos + 1, true)
                end
            end
        end
        if pack.kind == "names" then
            for _, bucket in pairs(pack.buckets) do
                local pos = bucket:find(needle, 1, true)
                while pos and #out < limit do
                    local ls = pos
                    while ls > 1 and bucket:byte(ls - 1) ~= 10 do ls = ls - 1 end
                    -- Only the translation column (right after the key) counts.
                    if bucket:find("\t", ls, true) == pos then add(bucket:sub(ls, pos - 1)) end
                    pos = bucket:find(needle, pos + 1, true)
                end
            end
        end
    end
    for _, pack in ipairs(active) do
        if pack.kind == "reverse" then
            local line = rawLine(pack, text)
            if line then
                for w in line:gmatch("[^\t]+") do add(w) end
            end
            local bucket = pack.buckets[bucketKey(text)]
            local pos = bucket and bucket:find("\n" .. text, 1, true)
            while pos and #out < limit do
                local tab = bucket:find("\t", pos + 1, true)
                local le = bucket:find("\n", pos + 1, true) or (#bucket + 1)
                if not tab or bucket:sub(pos + 1, pos + #text) ~= text then break end
                for w in bucket:sub(tab + 1, le - 1):gmatch("[^\t]+") do add(w) end
                pos = le <= #bucket and le or nil
            end
        end
    end
    if #out == 0 then
        for _, k in ipairs(Dict.ReverseSearch(text, limit)) do add(k) end
    end
    return out
end
-- True when any pack is active.
function Dict.IsLoaded()
    return #Packs.Active() > 0
end

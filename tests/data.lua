local T = ...
local ns = T.ns
local Dict = ns.Dict

-- Smoke tests against generated packs (tools/build_*.py); skipped when the
-- packs have not been built (they are generated in CI, not committed).
local function has(id)
    for _, p in ipairs(T.Stub.packs) do
        if p == id then return true end
    end
    return false
end

local function activate(source, target)
    ns.Packs.Reset()
    ns.Packs.Discover()
    Dict.SetSource(source)
    Dict.SetTarget(target)
    return ns.Packs.Activate(source, target)
end

local function restore()
    Dict.SetSource("enUS")
    Dict.SetTarget("zhCN")
end

T.test("data: English -> Chinese", function()
    if not (has("WowDict_ECDICT_enUS_zhCN") and has("WowDict_WoW_enUS") and has("WowDict_WoWNames_zhCN")) then return end
    local _, failed = activate("enUS", "zhCN")
    T.eq(next(failed), nil, "no load failures")
    T.eq(Dict.Get("the").level, 1, "difficulty level")
    local grew = Dict.Get("grew")
    T.eq(grew.level, Dict.Get("grow").level, "inflected form takes its base word's level")
    T.contains(table.concat(grew.defs, " "), "生长")
    T.eq(Dict.LookupWord("Arisen").lemma, "arise", "irregular redirect")
    T.eq(Dict.LookupAt({ "we", "look", "forward", "to", "it" }, 3).key, "look forward to")
    local n = Dict.LookupWord("Nightsabers")
    T.contains(n.official or n.wowWord, "夜刃豹")
    T.eq(n.coined, true)
    T.eq(Dict.LookupWord("Teldrassil").official, "泰达希尔")
    T.eq(Dict.LookupPhrase("Thunder Bluff").official, "雷霆崖")
    T.ok(not Dict.LookupWord("strength").coined, "real English word is not coined")
    T.eq(Dict.ReverseLookup("你")[1], "you", "Chinese -> English")
    T.eq(Dict.ReverseLookup("泰达希尔")[1], "teldrassil", "official name -> English via ID")
    restore()
end)

T.test("data: German -> Chinese (HanDeDict + WoW names)", function()
    if not (has("WowDict_HanDeDict_deDE_zhCN") and has("WowDict_WoW_deDE")) then return end
    activate("deDE", "zhCN")
    T.contains(table.concat(Dict.LookupWord("Bär").defs, " "), "熊")
    T.eq(Dict.LookupWord("Teldrassil").official, "泰达希尔")
    T.eq(Dict.LookupWord("Donnerfels").official, "雷霆崖")
    restore()
end)

T.test("data: Chinese -> English (CC-CEDICT + WoW names)", function()
    if not (has("WowDict_CEDICT_zhCN_enUS") and has("WowDict_WoW_zhCN") and has("WowDict_WoWNames_enUS")) then return end
    activate("zhCN", "enUS")
    T.eq(Dict.Get("狼").defs[1], "wolf")
    T.eq(Dict.Get("泰达希尔").official, "Teldrassil")
    restore()
end)

T.test("data: every bucket entry is well formed", function()
    local bad = 0
    for _, id in ipairs(T.Stub.packs) do
        local dir = T.root .. "/" .. id .. "/"
        for line in io.lines(dir .. id .. ".toc") do
            line = line:gsub("\r", "")
            if line:find("^%l+%.lua$") then
                local src = assert(io.open(dir .. line, "rb")):read("*a")
                for entry in src:gmatch("\n([^\n]*)") do
                    if entry ~= "" and not entry:find("^B%(") and not entry:find("^%]=*%]%)")
                        and not entry:find("^local ") and not entry:find("^[^\t]+\t") then
                        bad = bad + 1
                    end
                end
            end
        end
    end
    T.eq(bad, 0)
end)

-- Common words per game language; every general pack must know one of them.
local COMMON = {
    enUS = { "dragon", "water", "fire" }, deDE = { "drache", "wasser", "feuer" },
    frFR = { "dragon", "eau", "feu" }, esES = { "dragón", "agua", "fuego" }, esMX = { "dragón", "agua", "fuego" },
    itIT = { "drago", "acqua", "fuoco" }, ptBR = { "dragão", "água", "fogo" },
    ruRU = { "дракон", "вода", "огонь" }, koKR = { "용", "물", "불" },
    zhCN = { "龙", "水", "火" }, zhTW = { "龍", "水", "火" },
}

local function bucketOf(key)
    return #key >= 2 and key:sub(1, 2) or key .. " "
end

-- Problems in a general pack's lines: bad levels and dangling @redirects.
local function checkGeneral(p)
    local lines, bad = 0, {}
    for _, text in pairs(p.buckets) do
        for line in text:gmatch("[^\n]+") do
            lines = lines + 1
            local key, rest = line:match("^([^\t]+)\t(.*)$")
            local problem
            if not key then
                problem = "no key"
            elseif rest:sub(1, 1) == "@" then
                local lemma = rest:sub(2)
                local b = p.buckets[bucketOf(lemma)]
                if not (b and b:find("\n" .. lemma .. "\t", 1, true)) then problem = "dangling redirect" end
            else
                local level = tonumber(rest:match("^(%d+)\t"))
                if not (level and level >= 1 and level <= 10) then problem = "level" end
            end
            if problem and #bad < 3 then bad[#bad + 1] = problem .. ": " .. line:sub(1, 60) end
        end
    end
    return lines, bad
end

T.test("data: every pack loads; general packs are graded and find a common word", function()
    if #T.Stub.packs == 0 then return end
    local Packs, kinds = ns.Packs, {}
    for _, id in ipairs(T.Stub.packs) do
        Packs.Reset()
        Packs.Discover()
        local p
        for _, x in ipairs(Packs.All()) do
            if x.id == id then p = x end
        end
        T.ok(p, id .. " not discovered")
        local loaded, err = T.Stub.loadAddOn(id)
        T.ok(loaded and p.loaded, id .. " failed to load: " .. tostring(err))
        T.ok(next(p.buckets) or next(p.glossary) or p.concepts, id .. " is empty")
        kinds[p.kind] = (kinds[p.kind] or 0) + 1
        if p.kind == "general" then
            T.eq(p.levels, 10, id .. " declares levels")
            local lines, bad = checkGeneral(p)
            T.ok(lines > 0, id .. " has no entries")
            T.eq(#bad, 0, id .. ": " .. table.concat(bad, "; "))
            -- Look up through Dict with only this pack active.
            local source, target = p.source:match("^[^,]+"), p.target:match("^[^,]+")
            local others = {}
            for _, x in ipairs(Packs.All()) do
                if x.id ~= id then others[x.id] = true end
            end
            Dict.SetSource(source)
            Dict.SetTarget(target)
            Packs.Activate(source, target, others)
            local found
            for _, w in ipairs(COMMON[source]) do
                local e = Dict.LookupWord(w)
                if e and #e.defs > 0 then
                    found = e
                    break
                end
            end
            T.ok(found, id .. " knows none of " .. table.concat(COMMON[source], ", "))
            T.ok(found.level and found.level >= 1 and found.level <= 10, id .. " entry has no level")
        end
        Packs.Reset()
        collectgarbage("collect")
    end
    T.ok((kinds.general or 0) > 0, "no general packs")
    restore()
end)
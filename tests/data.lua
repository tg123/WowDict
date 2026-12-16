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

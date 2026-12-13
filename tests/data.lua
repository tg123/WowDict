local T = ...
local ns = T.ns
local Dict = ns.Dict

-- Smoke tests against the generated packs (loaded via the LoadAddOn stub).
T.test("data: real packs load and resolve common and WoW words", function()
    local active, failed = T.realPacks()
    T.eq(next(failed), nil, "no load failures")
    T.eq(#active, 3)
    T.eq(active[1].id, "WowDict_WoW_enUS_zhCN", "names pack has priority")
    T.eq(Dict.Get("the").level, 1, "difficulty level")
    T.ok(Dict.Get("sapient").level >= 8, "rare word")
    local grew = Dict.Get("grew")
    T.eq(grew.level, 1, "inflected form takes its base word's level")
    T.contains(table.concat(grew.defs, " "), "生长", "and its meanings")
    T.ok(#Dict.LookupWord("abandoned").defs > 0, "abandoned")
    T.contains(Dict.LookupWord("went").defs[1], "go")
    T.eq(Dict.LookupWord("wolves").key, "wolf")
    T.eq(Dict.LookupWord("Arisen").lemma, "arise", "irregular redirect")
    T.ok(Dict.LookupWord("a"), "single-letter bucket")
    T.eq(Dict.LookupAt({ "we", "look", "forward", "to", "it" }, 3).key, "look forward to")

    local n = Dict.LookupWord("Nightsabers")
    T.eq(n.official, "夜刃豹")
    T.eq(n.coined, true)
    T.eq(Dict.Get("aggro").wow ~= nil, true, "glossary")
    T.contains(Dict.LookupWord("murlocs").official or Dict.LookupWord("murlocs").wowWord, "鱼人")
    T.eq(Dict.LookupPhrase("Thunder Bluff").official, "雷霆崖")
    T.eq(Dict.LookupWord("Teldrassil").official, "泰达希尔")
    T.ok(not Dict.LookupWord("strength").coined, "real English word is not coined")
    T.eq(Dict.ReverseLookup("你")[1], "you", "Chinese -> English")
    T.eq(Dict.ReverseLookup("狼")[1], "wolf")
    T.eq(Dict.ReverseLookup("夜刃豹")[1], "nightsaber", "official WoW name first")
    T.eq(Dict.Get("你"), nil, "reverse pack is not used for English lookups")
end)

T.test("data: every bucket entry is well formed", function()
    local bad = 0
    for _, id in ipairs({ "WowDict_enUS_zhCN", "WowDict_WoW_enUS_zhCN", "WowDict_zhCN_enUS" }) do
        local dir = T.root .. "/" .. id .. "/"
        for line in io.lines(dir .. id .. ".toc") do
            line = line:gsub("\r", "")
            if line:find("^%l+%.lua$") then
                local src = assert(io.open(dir .. line, "rb")):read("*a")
                for entry in src:gmatch("\n([^\n]*)") do
                    if entry ~= "" and not entry:find("^B%(") and not entry:find("^%]=*%]%)")
                        and not entry:find("^local ") and not entry:find("^[%w\128-\255][^\t]*\t") then
                        bad = bad + 1
                    end
                end
            end
        end
    end
    T.eq(bad, 0)
end)

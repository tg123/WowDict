local T = ...
local Dict = T.ns.Dict

local function fixture()
    Dict.Reset()
    T.ns.AddBucket("go", "go\tgəʊ\tv. 去\tn. 尝试\n")
    T.ns.AddBucket("we", "went\t@go\n")
    T.ns.AddBucket("wo", "wolf\twʊlf\tn. 狼\n")
    T.ns.AddBucket("lo", "look\tlʊk\tv. 看\nlook forward to\t\t期望, 盼望\n")
    T.ns.AddBucket("fo", "forward\t\tadv. 向前\n")
    T.ns.AddBucket("fr", "frost\t\tn. 霜\n")
end

T.test("dict: exact, redirect and lemma lookups", function()
    fixture()
    local e = Dict.Get("go")
    T.eq(e.phonetic, "gəʊ")
    T.eq(#e.defs, 2)
    T.eq(e.defs[2], "n. 尝试")

    local w = Dict.Get("went")
    T.eq(w.key, "go")
    T.eq(w.from, "went")

    local l = Dict.LookupWord("Wolves,")
    T.eq(l.key, "wolf")
    T.eq(l.form, "wolves")
    T.eq(l.defs[1], "n. 狼")
    T.eq(Dict.LookupWord("zzzz"), nil)
end)

T.test("dict: hyphenated words fall back to their parts", function()
    fixture()
    T.eq(Dict.LookupWord("Frost-touched").key, "frost")
end)

T.test("dict: phrases containing the hovered word win over single words", function()
    fixture()
    local words = { "I", "look", "forward", "to", "it" }
    for _, idx in ipairs({ 2, 3, 4 }) do
        local e, i, j = Dict.LookupAt(words, idx)
        T.eq(e.key, "look forward to", "index " .. idx)
        T.eq(i, 2)
        T.eq(j, 4)
    end
    T.eq(Dict.LookupAt(words, 5), nil)
    local e, i, j = Dict.LookupAt({ "looked", "up" }, 1)
    T.eq(e.key, "look")
    T.eq(i, 1)
    T.eq(j, 1)
end)

T.test("dict: unknown glued words split into two known parts", function()
    fixture()
    T.ns.AddBucket("sh", "shadow\t\tn. 阴影\n")
    T.ns.AddBucket("sa", "saber\t\tn. 军刀\n")
    local e, i, j = Dict.LookupAt({ "Young", "Shadowsabers" }, 2)
    T.ok(e and e.compound, "compound")
    T.eq(e.key, "shadow + sabers")
    T.eq(e.parts[2][2].key, "saber")
    T.eq(i, 2)
    T.eq(j, 2)
    T.eq(Dict.LookupCompound("shadowxyz"), nil)
    T.eq(Dict.LookupCompound("Shadow-saber"), nil, "only plain letters")
    local text = T.ns.UI.FormatEntry(e, "Shadowsabers")
    T.contains(text, "shadow: n. 阴影")
    T.contains(text, "sabers: （WoW）", "glossary meaning first")
end)

T.test("dict: glossary entries work without the data addon", function()
    Dict.Reset()
    local e = Dict.LookupWord("Murlocs")
    T.eq(e.wow, "鱼人")
    T.eq(#e.defs, 0)
    T.eq(Dict.LookupPhrase("Molten Core").wow, "熔火之心")
    T.eq(Dict.LookupPhrase("Un'Goro Crater").wow, "安戈洛环形山")
    T.eq(Dict.LookupPhrase("Molten"), nil, "single words are not phrases")
end)

T.test("dict: load reports a missing data addon", function()
    Dict.Reset()
    local saved = T.Stub.loadAddOn
    T.Stub.loadAddOn = function() return false, "DISABLED" end
    local ok, reason = Dict.Load()
    T.Stub.loadAddOn = saved
    T.eq(ok, false)
    T.eq(reason, "DISABLED")
    Dict.Reset()
end)

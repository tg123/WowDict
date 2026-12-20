local T = ...
local Dict = T.ns.Dict

local GENERAL = {
    go = "go\tgəʊ\tv. 去\tn. 尝试\n",
    we = "went\t@go\n",
    wo = "wolf\twʊlf\tn. 狼\n",
    lo = "look\tlʊk\tv. 看\nlook forward to\t\t期望, 盼望\n",
    fo = "forward\t\tadv. 向前\n",
    fr = "frost\t\tn. 霜\n",
    sh = "shadow\t\tn. 阴影\n",
    sa = "saber\t\tn. 军刀\n",
    yo = "young\t\tadj. 年轻的\n",
    st = "strength\t\tn. 力量\n",
}
local NAMES = {
    ni = "nightsaber\t夜刃豹\tn\tw\n",
    yo = "young nightsaber\t幼年夜刃豹\tn\t\n",
    te = "teldrassil\t泰达希尔\tz\tw\n",
    th = "thistlefur\t蓟皮\tw\tw\n",
    st = "strength\t力量\ts\t\n",
}

local function fixture()
    T.fixture(GENERAL, NAMES)
end

T.test("dict: exact, redirect and lemma lookups", function()
    fixture()
    local e = Dict.Get("go")
    T.eq(e.phonetic, "gəʊ")
    T.eq(#e.defs, 2)
    T.eq(e.defs[2], "n. 尝试")

    local w = Dict.Get("went")
    T.eq(w.lemma, "go")
    T.eq(w.defs[1], "v. 去")

    local l = Dict.LookupWord("Wolves,")
    T.eq(l.key, "wolf")
    T.eq(l.form, "wolves")
    T.eq(l.defs[1], "n. 狼")
    T.eq(Dict.LookupWord("zzzz"), nil)
end)

T.test("dict: names packs add official names and WoW coinage flags", function()
    fixture()
    local n = Dict.LookupWord("Nightsabers")
    T.eq(n.official, "夜刃豹")
    T.eq(n.officialKind, "n")
    T.eq(n.coined, true)
    local s = Dict.Get("strength")
    T.eq(s.official, "力量")
    T.eq(s.coined, nil, "real English word")
    T.eq(s.defs[1], "n. 力量", "general definition merged from the other pack")
    T.eq(Dict.Get("thistlefur").wowWord, "蓟皮", "learned word")
    local e, i, j = Dict.LookupAt({ "Young", "Nightsaber", "slain" }, 2)
    T.eq(e.official, "幼年夜刃豹")
    T.eq(i, 1)
    T.eq(j, 2)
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
    T.contains(text, "sabers: n. 军刀")
end)

T.test("dict: glossary entries", function()
    fixture()
    local e = Dict.LookupWord("Murlocs")
    T.eq(e.wow, "鱼人")
    T.eq(#e.defs, 0)
    T.eq(Dict.LookupPhrase("Molten Core").wow, "熔火之心")
    T.eq(Dict.LookupPhrase("Un'Goro Crater").wow, "安戈洛环形山")
    T.eq(Dict.LookupPhrase("Molten"), nil, "single words are not phrases")
end)

T.test("dict: multilingual glossary works for every language pair", function()
    fixture()
    local Packs = T.ns.Packs
    Packs.Register({ id = "T_gloss", kind = "glossary", source = "*", target = "*", priority = 5 })
    assert(loadfile(T.root .. "/WowDict_Glossary/Glossary.lua"))("T_gloss")
    Packs.Activate("enUS", "zhCN")
    T.contains(Dict.LookupWord("boost").wow, "代练")
    T.contains(Dict.LookupWord("Adds").wow, "增援")
    Packs.Activate("enUS", "koKR")
    T.contains(Dict.LookupWord("boost").wow, "쩔")
    Packs.Activate("zhCN", "enUS")
    T.contains(Dict.Get("代练").wow, "boost")
    Packs.Activate("deDE", "ruRU")
    T.contains(Dict.Get("twink").wow, "твинк")
    Packs.Activate("esMX", "frFR") -- esMX falls back to esES
    T.contains(Dict.Get("tanque").wow, "tank —")
    Packs.Activate("ruRU", "zhTW")
    T.contains(Dict.Get("вайп").wow, "團滅")
    local entries = 0
    for _ in pairs(Packs.ProjectGlossary({ { enUS = "x | y" }, { deDE = "z | w" } }, "enUS", "deDE")) do entries = entries + 1 end
    T.eq(entries, 0, "concepts without a target explanation are skipped")
end)

T.test("dict: only packs for the active language pair are used", function()
    fixture()
    T.ns.Packs.Register({ id = "T_de", kind = "general", source = "deDE", target = "zhCN", priority = 1 })
    T.ns.Pack("T_de")("wo", "wolf\t\tde-wolf\n")
    T.ns.Packs.Activate("enUS", "zhCN")
    T.eq(Dict.Get("wolf").defs[1], "n. 狼")
    T.ns.Packs.Activate("deDE", "zhCN")
    T.eq(Dict.Get("wolf").defs[1], "de-wolf")
    local targets = T.ns.Packs.Targets("enUS")
    T.eq(#targets, 1)
    T.eq(targets[1], "zhCN")
end)

T.test("dict: names format with priority order", function()
    fixture()
    local text = T.ns.UI.FormatEntry(Dict.LookupWord("Nightsaber"), "Nightsaber")
    T.contains(text, "[" .. T.ns.T.COINED .. "]")
    T.contains(text, "夜刃豹")
    local s = T.ns.UI.FormatEntry(Dict.Get("strength"), "Strength")
    T.contains(s, "[" .. T.ns.Locale.LanguageName("enUS") .. "]")
    T.contains(s, "n. 力量")
end)

T.test("dict: unfiltered lookups ignore difficulty for lemmas and general meanings", function()
    local ns = T.ns
    T.fixture({ wo = "wolf\t2\twʊlf\tn. 狼\n" }, { wo = "wolf\t沃尔夫\tn\t\n" })
    ns.ResetDict()
    ns.SetPackLevel("T_general", 3)
    local e = Dict.Get("wolf")
    T.eq(e.generalFiltered, true, "names entry kept while its general meanings are hidden")
    T.eq(#e.defs, 0)
    local u = Dict.GetUnfiltered("wolf")
    T.eq(u.official, "沃尔夫")
    T.eq(u.defs[1], "n. 狼", "general meanings rebuilt")
    T.eq(#Dict.Get("wolf").defs, 0, "cache keeps the filtered entry")

    T.fixture({ wo = "wolf\t2\twʊlf\tn. 狼\n" })
    ns.ResetDict()
    ns.SetPackLevel("T_general", 3)
    T.eq(Dict.LookupWord("wolves"), nil, "hidden from hover lookups")
    local l = Dict.LookupWordUnfiltered("wolves")
    T.eq(l.key, "wolf")
    T.eq(l.defs[1], "n. 狼")
    T.eq(ns.Wordbook.Translation("wolves"), "[wʊlf]; n. 狼")
    T.eq(Dict.LookupWord("wolves"), nil, "the filter still applies afterwards")
    ns.SetPackLevel("T_general", 1)
end)

T.test("dict: wordbook export neutralizes spreadsheet formulas", function()
    local ns = T.ns
    ns.db.wordList = {}
    T.fixture({ wo = "wolf\t1\twʊlf\tn. 狼\n" })
    ns.ResetDict()
    ns.Wordbook.Add("wolf", "=HYPERLINK(\"x\")")
    T.contains(ns.Wordbook.Export({ "wolf" }), "\"'=HYPERLINK(\"\"x\"\")\"")
    ns.db.wordList = {}
end)
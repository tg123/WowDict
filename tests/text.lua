local T = ...
local ns = T.ns

-- tests/textnorm_cases.tsv is written by tools/textnorm.py; the Lua
-- tokenizer + normaliser must produce the same name keys.
T.test("text: Lua keys match tools/textnorm.py for every script", function()
    local n = 0
    for line in io.lines(T.root .. "/tests/textnorm_cases.tsv") do
        line = line:gsub("\r", "")
        local locale, name, expected = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)$")
        if locale then
            local L = ns.Lemma.For(locale)
            local parts = {}
            for _, tok in ipairs(ns.Text.Tokenize(name)) do parts[#parts + 1] = L.Normalize(tok.text) end
            T.eq(table.concat(parts, " "), expected, locale .. " " .. name)
            n = n + 1
        end
    end
    T.ok(n >= 15, "cases read")
end)

T.test("text: Chinese hover segments the longest word around the cursor", function()
    local Hit, Dict = ns.Hit, ns.Dict
    local line = "幼年夜刃豹出没"
    -- Monospace by bytes: each CJK character is 3 units wide.
    local function mono(s) return #s end
    local hit = Hit.Locate({ text = line, width = 100, lineHeight = 10, justifyH = "LEFT",
        justifyV = "TOP", wrap = true, measure = mono }, 10, 5)
    T.eq(#hit.chars, 7)
    T.eq(hit.charIndex, 4, "刃 is under x=10")

    ns.Packs.Reset()
    ns.Packs.Register({ id = "T_zh", kind = "general", source = "zhCN", target = "enUS", priority = 20 })
    local B = ns.Pack("T_zh")
    local function add(word, def) B(word:sub(1, 2), word .. "\t\t" .. def .. "\n") end
    add("夜", "night")
    add("夜刃豹", "nightsaber")
    add("幼年", "young")
    Dict.SetSource("zhCN")
    ns.Packs.Activate("zhCN", "enUS")
    local e, i, j = Dict.LookupCJK(hit.chars, hit.charIndex)
    T.eq(e.defs[1], "nightsaber")
    T.eq(i, 3)
    T.eq(j, 5)
    local _, j2
    e, _, j2 = Dict.LookupCJK(hit.chars, 1)
    T.eq(e.defs[1], "young")
    T.eq(j2, 2)
    T.eq(Dict.LookupCJK(hit.chars, 7), nil, "unknown character")
    hit.rect = { left = 0, right = 21, top = 10, bottom = 0 }
    local r = Hit.CharRect(hit, 3, 5)
    T.eq(r.left, 6)
    T.eq(r.right, 15)
    Dict.SetSource("enUS")
end)

T.test("text: a Chinese word hidden by difficulty does not fall back to its characters", function()
    local Dict = ns.Dict
    local chars = {}
    for _, ch in ipairs({ "学", "习", "龙" }) do chars[#chars + 1] = { ch = ch } end
    ns.Packs.Reset()
    ns.Packs.Register({ id = "T_zh", kind = "general", source = "zhCN", target = "enUS", priority = 20, levels = 10 })
    ns.Packs.Register({ id = "T_zh_names", kind = "names", source = "zhCN", target = "enUS", priority = 10 })
    local B, N = ns.Pack("T_zh"), ns.Pack("T_zh_names")
    local function add(word, level, def) B(word:sub(1, 2), ("%s\t%d\t\t%s\n"):format(word, level, def)) end
    add("学习", 2, "to study")
    add("习", 6, "to practice")
    add("龙", 6, "dragon")
    N(("习龙"):sub(1, 2), "习龙\tXi Dragon\tn\t\n")
    Dict.SetSource("zhCN")
    ns.Packs.Activate("zhCN", "enUS")
    ns.SetPackLevel("T_zh", 3)
    local e, _, _, filtered = Dict.LookupCJK(chars, 1)
    T.eq(e, nil, "学习 is below the difficulty")
    T.eq(filtered, true)
    e, _, _, filtered = Dict.LookupCJK({ chars[1], chars[2] }, 2)
    T.eq(e, nil, "习 inside the hidden 学习 does not show instead")
    T.eq(filtered, true)
    e = Dict.LookupCJK(chars, 2)
    T.eq(e.official, "Xi Dragon", "a WoW name still wins at the same length")
    ns.Packs.Reset()
    ns.Packs.Register({ id = "T_zh", kind = "general", source = "zhCN", target = "enUS", priority = 20, levels = 10 })
    ns.Packs.Register({ id = "T_zh_names", kind = "names", source = "zhCN", target = "enUS", priority = 10 })
    B, N = ns.Pack("T_zh"), ns.Pack("T_zh_names")
    add("学习", 2, "to study")
    add("习", 6, "to practice")
    N(("习"):sub(1, 2), "习\tXi\tn\t\n")
    ns.Packs.Activate("zhCN", "enUS")
    local i, j
    e, i, j = Dict.LookupCJK(chars, 2)
    T.eq(e.official, "Xi", "a shorter WoW name inside a hidden word")
    T.eq(e.defs[1], "to practice")
    T.eq(i, 2)
    T.eq(j, 2)
    ns.SetPackLevel("T_zh", 1)
    T.eq(Dict.LookupCJK(chars, 2).defs[1], "to study", "shown again at level 1")
    Dict.SetSource("enUS")
end)

T.test("locale: every interface language has every string", function()
    local L = ns.Locale
    local function check(ref, tbl, path)
        for k, v in pairs(ref) do
            T.ok(tbl[k] ~= nil, path .. "." .. k .. " missing")
            if type(v) == "table" then check(v, tbl[k], path .. "." .. k) end
        end
    end
    for _, loc in ipairs(L.ALL) do
        T.ok(L.STRINGS[loc], loc)
        check(L.STRINGS.enUS, L.STRINGS[loc], loc)
    end
    L.Set("deDE")
    T.eq(L.LanguageName("zhCN"), "Vereinfachtes Chinesisch")
    T.eq(L.NativeName("frFR"), "Français", "pickers use each language's own name")
    T.eq(L.NativeName("esMX"), "Español (México)")
    T.eq(L.NativeName("zhTW"), "繁體中文")
    L.Set("zhCN")
    T.eq(ns.T.PACK_ROW:format(L.ShortName("enUS"), L.ShortName("zhCN"), "ECDICT"), "英 → 汉（ECDICT）")
    L.Set("enUS")
    T.eq(ns.T.PACK_ROW:format(L.ShortName("deDE"), L.ShortName("koKR"), "Wiktionary"), "DE → KO (Wiktionary)")
    L.Set("enUS")
end)

T.test("text: tokens keep byte offsets for non-ASCII words", function()
    local line = "«Großer» Bär!"
    local toks = ns.Text.Tokenize(line)
    T.eq(#toks, 2)
    T.eq(line:sub(toks[1].s, toks[1].e), "Großer")
    T.eq(line:sub(toks[2].s, toks[2].e), "Bär")
end)

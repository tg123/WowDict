local T = ...
local ns = T.ns
local Dict = ns.Dict

-- Smoke tests against the generated WowDict_Data (loaded via LoadAddOn stub).
T.test("data: real dictionary loads and resolves common words", function()
    Dict.Reset()
    T.ok(Dict.Load(), "WowDict_Data loads")
    T.ok(Dict.Get("the"), "the")
    T.ok(#Dict.LookupWord("abandoned").defs > 0, "abandoned")
    T.contains(Dict.LookupWord("went").defs[1], "go")
    T.eq(Dict.LookupWord("wolves").key, "wolf")
    T.eq(Dict.LookupWord("Arisen").key, "arise", "irregular redirect")
    T.ok(Dict.LookupWord("a"), "single-letter bucket")
    local e = Dict.LookupAt({ "we", "look", "forward", "to", "it" }, 3)
    T.eq(e.key, "look forward to")
    T.eq(Dict.LookupWord("murlocs").wow, "鱼人")
    T.eq(Dict.LookupAt({ "Young", "Nightsaber" }, 2).wow, "夜刃豹")
    local c = Dict.LookupAt({ "Thistlefur" }, 1)
    T.eq(c and c.key, "thistle + fur")
end)

T.test("data: every bucket entry is well formed", function()
    T.ok(Dict.Load())
    local bad = 0
    local root = T.root .. "/WowDict_Data/"
    for line in io.lines(root .. "WowDict_Data.toc") do
        line = line:gsub("\r", "")
        if line:find("%.lua$") then
            local src = assert(io.open(root .. line, "rb")):read("*a")
            for entry in src:gmatch("\n([^\n]*)") do
                if entry ~= "" and not entry:find("^B%(") and not entry:find("^%]=*%]%)") and not entry:find("^local ")
                    and not entry:find("^[%w][^\t]*\t") then
                    bad = bad + 1
                end
            end
        end
    end
    T.eq(bad, 0)
end)

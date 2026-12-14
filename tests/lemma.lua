local T = ...
local Lemma = T.ns.Lemma

local function has(list, v)
    for _, x in ipairs(list) do if x == v then return true end end
    return false
end

T.test("lemma: normalize strips punctuation, case and curly apostrophes", function()
    T.eq(Lemma.Normalize("\"Wolves,"), "wolves")
    T.eq(Lemma.Normalize("Orc\226\128\153s"), "orc's")
    T.eq(Lemma.Normalize("e.g."), "e.g.")
    T.eq(Lemma.Normalize("end."), "end")
    T.eq(Lemma.Normalize("---"), nil)
end)

T.test("lemma: candidates cover regular inflections", function()
    local cases = {
        { "wolves", "wolf" }, { "knives", "knife" }, { "cities", "city" }, { "boxes", "box" },
        { "murlocs", "murloc" }, { "stopped", "stop" }, { "baked", "bake" }, { "walked", "walk" },
        { "carried", "carry" }, { "making", "make" }, { "running", "run" }, { "dying", "die" },
        { "bigger", "big" }, { "larger", "large" }, { "happiest", "happy" }, { "happily", "happy" },
        { "orc's", "orc" }, { "warriors'", "warrior" }, { "quickly", "quick" }, { "footmen", "footman" },
    }
    for _, c in ipairs(cases) do
        T.ok(has(Lemma.Candidates(c[1]), c[2]), c[1] .. " -> " .. c[2])
    end
end)

T.test("lemma: exact word is tried first and short stems are dropped", function()
    local c = Lemma.Candidates("sing")
    T.eq(c[1], "sing")
    T.ok(not has(c, "s"))
    T.ok(not has(Lemma.Candidates("men"), "man"), "rules need a stem, like build_dict.py")
end)

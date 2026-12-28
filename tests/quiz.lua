local T = ...
local ns = T.ns
local WB, Quiz = ns.Wordbook, ns.Quiz

-- Runs fn with the quiz open on a fresh word list.
local function withQuiz(general, words, fn, names)
    T.fixture(general, names, {})
    ns.ResetDict()
    ns.db.wordList = {}
    for _, w in ipairs(words) do WB.Add(w[1], w[2]) end
    Quiz.Open()
    local ok, err = xpcall(function() fn(Quiz.Frame()) end, debug.traceback)
    Quiz.Frame():Hide()
    ns.db.wordList = {}
    if not ok then error(err, 0) end
end

-- Answers shown, and the number of the right one.
local function answers(f)
    local out, right = {}, nil
    for i, b in ipairs(f.options) do
        if b:IsShown() then
            out[#out + 1] = b.label:GetText()
            if b.right then right = i end
        end
    end
    return out, right
end

local function sorted(list)
    table.sort(list)
    return table.concat(list, "|")
end

local function click(b) b:GetScript("OnClick")(b) end

local DICT = {
    wo = "wolf\t3\twʊlf\tn. 狼\n", pe = "pelt\t3\tpelt\tn. 毛皮, 投掷\n", be = "bear\t3\t\tn. 熊\n",
    ri = "river\t3\t\tn. 河, 江\n", ru = "run\t3\t\tv. 跑\n", hi = "hide\t3\t\tn. 兽皮, 毛皮\n",
}

T.test("quiz: four different answers, one of them right", function()
    withQuiz(DICT, { { "wolf", "The wolf howls." } }, function(f)
        T.eq(f.word:GetText(), "wolf")
        T.eq(f.phonetic:GetText(), "[wʊlf]")
        T.eq(f.context:GetText(), "The wolf howls.")
        local places = {}
        for _ = 1, 100 do
            Quiz.Open()
            local list, right = answers(f)
            T.eq(#list, 4)
            T.eq(list[right], "n. 狼")
            places[right] = true
            local seen = {}
            for _, text in ipairs(list) do
                T.ok(not seen[text], "twice: " .. text)
                seen[text] = true
            end
            T.ok(not (seen["n. 毛皮, 投掷"] and seen["n. 兽皮, 毛皮"]), "answers share no meaning")
        end
        for i = 1, 4 do T.ok(places[i], "the right answer moves around") end
    end)
end)

T.test("quiz: answers count for the score and the review order, once each", function()
    withQuiz(DICT, { { "pelt" }, { "wolf" } }, function(f)
        T.eq(Quiz.Word(), "wolf")
        T.ok(not f.next:IsShown(), "answer first")
        T.eq(WB.Get("wolf").s, nil, "not reviewed until answered")
        local _, right = answers(f)
        click(f.options[right])
        T.eq(f.score:GetText(), ns.T.QUIZ_SCORE:format(1, 1))
        T.ok(f.options[right].icon:IsShown())
        T.eq(WB.Get("wolf").b, 1, "known better")
        T.ok(WB.Get("wolf").s)
        click(f.options[right % 4 + 1])
        T.eq(f.score:GetText(), ns.T.QUIZ_SCORE:format(1, 1), "only the first answer counts")
        T.eq(WB.Get("wolf").b, 1)

        click(f.next)
        T.eq(Quiz.Word(), "pelt")
        WB.Get("pelt").b = 3
        _, right = answers(f)
        local wrong = right % #answers(f) + 1
        click(f.options[wrong])
        T.eq(f.score:GetText(), ns.T.QUIZ_SCORE:format(1, 2))
        T.ok(f.options[wrong].icon:IsShown() and f.options[right].icon:IsShown(), "shows both")
        T.eq(WB.Get("pelt").b, nil, "back to the start")
        click(f.lookup)
        T.eq(ns.Lookup.State()[1], "pelt")
        ns.Lookup.Toggle()
        Quiz.Open()
        T.eq(f.score:GetText(), "", "a new round")
    end)
end)

T.test("quiz: a round asks each word once, then shows the result", function()
    withQuiz(DICT, { { "pelt" }, { "wolf" }, { "bear" }, { "hogger" } }, function(f)
        local seen = {}
        for i = 1, 3 do
            local word = Quiz.Word()
            T.ok(word and not seen[word], "question " .. i)
            seen[word] = true
            T.contains(f.title:GetText(), i .. " / 3", "words that cannot be asked do not count")
            local list, right = answers(f)
            click(f.options[word == "wolf" and right % #list + 1 or right])
            click(f.next)
        end
        T.eq(Quiz.Word(), nil, "over")
        T.eq(#answers(f), 0)
        T.eq(f.word:GetText(), ns.T.QUIZ_DONE)
        T.eq(f.context:GetText(), ns.T.QUIZ_SCORE:format(2, 3))
        T.contains(f.missed:GetText(), "n. 狼")
        T.ok(not f.missed:GetText():find("bear", 1, true), "only the wrong ones")
        WB.Add("river")
        T.eq(Quiz.Word(), nil, "a new word waits for the next round")
        T.ok(not f.lookup:IsShown())
        click(f.next)
        T.ok(Quiz.Word(), "again")
        T.contains(f.title:GetText(), "1 / 4")
        T.eq(f.missed:GetText(), "")
    end)
    local general, words = {}, {}
    for i = 1, 15 do
        local w = "w" .. string.char(96 + i)
        general[w] = ("%s\t3\t\tn. 义%d\n"):format(w, i)
        words[i] = { w }
    end
    withQuiz(general, words, function(f)
        T.eq(f.word:GetText(), ns.T.QUIZ_COUNT)
        T.eq(table.concat(answers(f), "|"), "5|10|" .. ns.T.QUIZ_ALL:format(15), "lengths the list is enough for")
        T.eq(Quiz.Word(), nil)
        WB.Remove("wa")
        T.eq(f.options[3].label:GetText(), ns.T.QUIZ_ALL:format(14), "follows the word list")
        for choice, count in ipairs({ 5, 10, 14 }) do
            click(f.options[choice])
            T.contains(f.title:GetText(), "1 / " .. count)
            for _ = 1, count do
                T.ok(Quiz.Word())
                click(f.options[1])
                click(f.next)
            end
            T.eq(f.word:GetText(), ns.T.QUIZ_DONE)
            click(f.next)
            T.eq(f.word:GetText(), ns.T.QUIZ_COUNT, "asked for each round")
        end
        click(f.options[3])
        WB.Remove(Quiz.Word())
        T.contains(f.title:GetText(), "1 / 13", "a removed word shortens the round")
    end)
end)

T.test("quiz: answers do not give themselves away", function()
    local general = {
        sa = "saluted\t7\t\tv. 致敬( salute的过去式和过去分词 ); 赞扬\n", be = "bear\t7\t\tn. 熊\n",
        ja = "january\t7\t\tJanuary (first month): 一月, 元月\n", sq = "squid\t7\t\tn. sea animal: 鱿鱼\n",
    }
    withQuiz(general, { { "saluted" } }, function(f)
        local list, right = answers(f)
        T.eq(list[right], "v. 致敬; 赞扬", "without the base form")
        T.eq(sorted(list), "n. 熊|n. 鱿鱼|v. 致敬; 赞扬|一月, 元月", "without the gloss in English")
    end)
    withQuiz({ lo = "loong\t3\t\tsurname Long\tdragon\n", be = "bear\t3\t\tn. 熊\n" }, { { "loong" } }, function(f)
        local list, right = answers(f)
        T.eq(list[right], "dragon", "a real meaning before a family name")
    end)
end)

T.test("quiz: WoW names stand next to WoW names, compounds next to compounds", function()
    local names = {
        mo = "molten core\t熔火之心\tz\t\n", wa = "wailing caverns\t哀嚎洞穴\tz\t\n",
        go = "gorgrond\t戈尔隆德\tz\t\n", na = "nagrand\t纳格兰\tz\t\n", ho = "hogger\tHogger\tn\t\n",
        qu = "quest credit 1\tQuest - Credit (1)\tz\t\n",
    }
    withQuiz(DICT, { { "molten core" } }, function(f)
        T.eq(sorted((answers(f))), "哀嚎洞穴|戈尔隆德|熔火之心|纳格兰")
    end, names)
    withQuiz(DICT, { { "wolfpelt" } }, function(f)
        local list, right = answers(f)
        T.eq(list[right], "n. 狼 + n. 毛皮, 投掷", "without the parts' names")
        for _, text in ipairs(list) do T.contains(text, " + ") end
    end)
end)

T.test("quiz: dictionary words fill in when too few random answers are usable", function()
    withQuiz(DICT, { { "molten core" } }, function(f)
        for _ = 1, 30 do
            Quiz.Open()
            local list, right = answers(f)
            T.eq(#list, 4)
            T.eq(list[right], "熔火之心")
            T.contains(table.concat(list, "|"), "纳格兰", "usable names first")
        end
    end, { mo = "molten core\t熔火之心\tz\t\n", na = "nagrand\t纳格兰\tz\t\n", ho = "hogger\tHogger\tn\t\n" })
    withQuiz(DICT, { { "wolfpelt" } }, function(f)
        for _ = 1, 30 do
            Quiz.Open()
            T.eq(#answers(f), 2, "bear, river and run make one pair without a meaning of wolf or pelt")
        end
    end)
end)

T.test("quiz: skips words that cannot be asked and follows the word list", function()
    withQuiz(DICT, {}, function(f)
        T.eq(f.context:GetText(), ns.T.WORDBOOK_EMPTY, "says how to add words")
        T.eq(#answers(f), 0)
        WB.Add("xyzzy")
        WB.Add("hogger")
        T.eq(Quiz.Word(), nil, "no translation, or the name itself")
        T.eq(f.context:GetText(), ns.T.NOT_FOUND)
        WB.Add("wolf")
        T.eq(Quiz.Word(), "wolf")
        WB.Add("pelt")
        T.eq(Quiz.Word(), "wolf", "a new word waits for its turn")
        WB.Remove("wolf")
        T.eq(Quiz.Word(), "pelt", "a removed word is not asked")
    end, { ho = "hogger\tHogger\tn\t\n" })
end)

T.test("quiz: random dictionary words of a similar difficulty come first", function()
    local rare = {}
    for i = 1, 50 do rare[i] = ("rare%02d\t10\t\tn. 生僻%d\n"):format(i, i) end
    T.fixture({ ra = table.concat(rare), wo = "wolf\t3\t\tn. 狼\nwolves\t@wolf\n", be = "bear\t4\t\tn. 熊\n" })
    for _ = 1, 20 do
        local keys, at = ns.Dict.Random(20, false, 3), {}
        for i, k in ipairs(keys) do at[k] = i end
        T.eq(#keys, 20, "filled up with others")
        T.eq(at.wolves, nil, "no pointers to other entries")
        T.ok((at.wolf or 1) <= 2 and (at.bear or 1) <= 2)
    end
    T.fixture({}, {})
    T.eq(#ns.Dict.Random(5), 0, "no dictionary")
end)

T.test("quiz: opens from the word list and the key binding", function()
    withQuiz(DICT, { { "wolf" } }, function(f)
        EventRegistry:TriggerEvent("WowDict.Binding", "QUIZ")
        T.ok(not f:IsShown())
        ns.Lookup.ShowTab("book")
        click(ns.Lookup.Frame().quiz)
        T.ok(f:IsShown())
        T.ok(not ns.Lookup.IsShown(), "the list would show the answers")
        EventRegistry:TriggerEvent("WowDict.Binding", "QUIZ")
        ns.Lookup.ShowTab("book")
        EventRegistry:TriggerEvent("WowDict.Binding", "QUIZ")
        T.ok(f:IsShown())
        T.ok(not ns.Lookup.IsShown(), "the key binding hides it too")
    end)
end)

T.test("quiz: starring a word in the open dictionary does not close it", function()
    local function star(word)
        ns.Lookup.ShowTab("search")
        ns.Lookup.ToggleStar(word)
        local shown = ns.Lookup.IsShown()
        ns.Lookup.Frame():Hide()
        T.ok(shown, "the dictionary stays open")
    end
    withQuiz(DICT, {}, function()
        star("wolf")
        T.eq(Quiz.Word(), "wolf", "asks the first word")
    end)
    local words = { { "wolf" }, { "pelt" }, { "bear" }, { "river" }, { "run" }, { "hide" } }
    withQuiz(DICT, words, function(f)
        star("wolfpelt")
        T.eq(f.word:GetText(), ns.T.QUIZ_COUNT)
        T.eq(f.options[2].label:GetText(), ns.T.QUIZ_ALL:format(7), "counts the new word")
    end)
end)

T.test("quiz: a wrong answer counts after the word's dictionary is turned off", function()
    withQuiz({ wo = "wolf\t3\t\tn. 狼|犬\n", be = DICT.be, ri = DICT.ri }, { { "wolf" } }, function(f)
        local list, right = answers(f)
        ns.Packs.Reset()
        ns.Dict.ClearCache()
        click(f.options[right % #list + 1])
        T.eq(f.score:GetText(), ns.T.QUIZ_SCORE:format(0, 1))
        T.ok(f.next:IsShown())
        click(f.next)
        T.eq(f.word:GetText(), ns.T.QUIZ_DONE)
        T.contains(f.missed:GetText(), "n. 狼||犬", "listed with its translation, escaped once")
    end)
end)

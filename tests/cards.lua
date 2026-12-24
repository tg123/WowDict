local T = ...
local ns, Stub = T.ns, T.Stub
local WB, Cards = ns.Wordbook, ns.Cards

-- Runs fn with a fresh word list and card settings, then turns the cards off.
local function withCards(settings, words, fn)
    T.fixture({ wo = "wolf\twʊlf\tn. 狼\n", pe = "pelt\tpelt\tn. 毛皮\n" })
    ns.ResetDict()
    local old = ns.db.cards
    ns.db.wordList = {}
    ns.db.cards = ns.CopyDefaults(settings, ns.DEFAULTS.cards)
    for _, w in ipairs(words) do WB.Add(w[1], w[2]) end
    Cards.SetEnabled(true)
    if not Cards.Card() then Stub.Tick(0) end
    local card = Cards.Card()
    local ok, err = xpcall(function() fn(card) end, debug.traceback)
    card.IsMouseOver = nil
    Cards.SetEnabled(false)
    ns.db.cards, ns.db.wordList = old, {}
    if not ok then error(err, 0) end
end

local TWO = { { "pelt", "Bring me a pelt" }, { "wolf", "The wolf howls." } }

T.test("cards: rotate at the interval and reveal the translation later", function()
    withCards({ interval = 10, reveal = 3 }, TWO, function(card)
        Stub.Tick(0.1)
        T.ok(card:IsShown())
        T.eq(card.word:GetText(), "wolf", "newest first")
        T.eq(card.phonetic:GetText(), "[wʊlf]")
        T.eq(card.context:GetText(), "The wolf howls.")
        T.eq(card.meaning:GetText(), "n. 狼")
        Stub.Tick(2.5)
        T.eq(card.meaning._alpha, 0, "translation still hidden")
        Stub.Tick(0.5)
        T.eq(card.meaning._alpha, 1, "revealed")
        Stub.Tick(6)
        T.eq(Cards.Word(), "wolf")
        T.ok(card:IsShown(), "stays until the next word")
        Stub.Tick(1)
        T.eq(Cards.Word(), "pelt")
        T.eq(card.meaning._alpha, 0, "hidden again for the next word")
    end)
end)

T.test("cards: hide after the display time until the next word", function()
    withCards({ interval = 60, show = 5, reveal = 30 }, TWO, function(card)
        Stub.Tick(2)
        T.eq(card.meaning._alpha, 0)
        Stub.Tick(1)
        T.eq(card.meaning._alpha, 1, "a late reveal still comes before the card goes")
        Stub.Tick(3)
        T.ok(not card:IsShown(), "gone after its display time")
        Stub.Tick(50)
        T.ok(not card:IsShown())
        Stub.Tick(5)
        T.ok(card:IsShown())
        T.eq(Cards.Word(), "pelt")
    end)
end)

T.test("cards: pointing at the card holds it after the reveal", function()
    withCards({ interval = 10, show = 5, reveal = 2 }, TWO, function(card)
        Stub.Tick(1)
        T.ok(not card.controls:IsShown())
        card.IsMouseOver = function() return true end
        Stub.Tick(0.5)
        T.ok(card.controls:IsShown(), "answer buttons")
        T.eq(card.meaning._alpha, 0, "no spoiler just for pointing")
        for _ = 1, 20 do Stub.Tick(5) end
        T.eq(Cards.Word(), "wolf")
        T.ok(card:IsShown())
        T.eq(card.meaning._alpha, 1)
        card.IsMouseOver = nil
        Stub.Tick(2.5)
        T.ok(card:IsShown(), "the remaining time still runs")
        Stub.Tick(1)
        T.ok(not card:IsShown())
    end)
end)

T.test("cards: click reveals, then opens the dictionary entry", function()
    withCards({ interval = 60, reveal = 10 }, TWO, function(card)
        Stub.Tick(1)
        card:GetScript("OnClick")(card, "LeftButton")
        Stub.Tick(1)
        T.eq(card.meaning._alpha, 1)
        T.ok(not ns.Lookup.IsShown())
        card:GetScript("OnClick")(card, "LeftButton")
        T.ok(ns.Lookup.IsShown())
        T.eq(ns.Lookup.State()[1], "wolf")
        ns.Lookup.Toggle()
    end)
end)

T.test("cards: known words come up less often than the others", function()
    withCards({}, { { "a" }, { "b" }, { "c" } }, function(card)
        local seen = {}
        for _ = 1, 200 do
            local w = Cards.Word()
            seen[w] = (seen[w] or 0) + 1
            local button = w == "a" and card.known or card.again
            button:GetScript("OnClick")(button)
            T.ok(Cards.Word() ~= w, "never the same word twice in a row")
        end
        T.ok(seen.a >= 2, "still comes back")
        T.ok(seen.a * 4 < seen.b, "a " .. seen.a .. ", b " .. seen.b)
        T.eq(WB.Get("a").b, 5, "capped")
        WB.Seen("a")
        T.eq(WB.Get("a").b, 4, "looking a word up again makes it less known")
        T.eq(WB.Get("b").b, nil)
    end)
end)

T.test("cards: follow changes to the word list", function()
    withCards({}, {}, function(card)
        Stub.Tick(0.1)
        T.eq(card.meaning:GetText(), ns.T.WORDBOOK_EMPTY, "says how to add words")
        WB.Add("wolf", "The wolf howls.")
        T.eq(Cards.Word(), "wolf")
        WB.Add("pelt")
        T.eq(Cards.Word(), "wolf", "a new word waits for its turn")
        WB.Remove("wolf")
        T.eq(Cards.Word(), "pelt", "a removed word leaves the card")
        WB.Seen("pelt", "Pelt")
        WB.Seen("pelt", "Bring me a pelt")
        WB.Seen("pelt", "Pelt")
        T.eq(WB.Get("pelt").ctx, "Bring me a pelt", "looking it up on its card keeps the sentence")
    end)
end)

T.test("cards: hidden and paused in combat", function()
    withCards({ interval = 10 }, TWO, function(card)
        Stub.Tick(1)
        local combat = InCombatLockdown
        InCombatLockdown = function() return true end
        Stub.Tick(100)
        local hidden = not card:IsShown()
        ns.db.cards.hideInCombat = false
        Stub.Tick(1)
        local shown = card:IsShown()
        InCombatLockdown = combat
        T.ok(hidden)
        T.ok(shown, "unless turned off")
        T.eq(Cards.Word(), "wolf", "time stood still")
    end)
end)

T.test("cards: the next card fades in under a pointer that stays after answering", function()
    withCards({ interval = 60, reveal = 0 }, TWO, function(card)
        Stub.Tick(1)
        card.IsMouseOver = function() return true end
        Stub.Tick(0.1)
        card.known:GetScript("OnClick")(card.known)
        T.eq(Cards.Word(), "pelt")
        for _ = 1, 5 do Stub.Tick(0.1) end
        T.eq(card.content._alpha, 1, "word visible")
        T.eq(card.meaning._alpha, 1, "translation visible")
    end)
end)

T.test("cards: a word removed while combat hides the card does not come back", function()
    withCards({ interval = 60, show = 10 }, { { "a" }, { "b" }, { "c" } }, function(card)
        Stub.Tick(1)
        T.eq(Cards.Word(), "c")
        local combat = InCombatLockdown
        InCombatLockdown = function() return true end
        Stub.Tick(1)
        WB.Remove("c")
        local shown = card:IsShown()
        InCombatLockdown = combat
        T.ok(not shown, "still hidden in combat")
        Stub.Tick(0.1)
        T.ok(card:IsShown())
        T.eq(Cards.Word(), "b")
        Stub.Tick(10)
        T.ok(not card:IsShown(), "display time over")
        WB.Remove("b")
        Stub.Tick(1)
        T.ok(not card:IsShown(), "a change between two cards does not bring the next one early")
    end)
end)

T.test("cards: a word that is not ASCII opens its own entry", function()
    withCards({ reveal = 0 }, { { "\195\169t\195\169" } }, function(card) -- été
        ns.Pack("T_general")("\195\169", "\195\169t\195\169\t\tn. 夏天\n")
        -- Also the translation of another word, which a reverse search would open.
        ns.Pack("T_names")("su", "summer\t\195\169t\195\169\tw\t\n")
        Stub.Tick(1)
        card:GetScript("OnClick")(card, "LeftButton")
        local results, detail = ns.Lookup.State()
        T.eq(results[1], "\195\169t\195\169")
        T.contains(detail, "夏天")
        -- The client may report the text change after the window has opened.
        local box = ns.Lookup.Frame().box
        box:GetScript("OnTextChanged")(box)
        T.eq(ns.Lookup.State()[1], "\195\169t\195\169", "still the word, not a reverse search")
        ns.Lookup.Toggle()
    end)
end)

T.test("cards: a search after opening a word that is not ASCII is a reverse search again", function()
    withCards({}, {}, function()
        local word = "\195\169t\195\169" -- été
        ns.Pack("T_general")("\195\169", word .. "\t\tn. 夏天\n")
        ns.Pack("T_names")("su", "summer\t" .. word .. "\tw\t\n")
        local function first() return ns.Lookup.State()[1] end
        local function typeText(text)
            local box = ns.Lookup.Frame().box
            box:SetText(text)
            box:GetScript("OnTextChanged")(box)
        end
        local others = {
            ["another word"] = function() typeText("summer") end,
            ["an empty box"] = function() typeText("") end,
            ["the other tab"] = function()
                ns.Lookup.ShowTab("book")
                ns.Lookup.ShowTab("search")
            end,
        }
        for name, other in pairs(others) do
            ns.Lookup.OpenWord(word)
            T.eq(first(), word)
            other()
            typeText(word)
            T.eq(first(), "summer", "after " .. name)
        end
        ns.Lookup.OpenWord(word)
        T.eq(first(), word)
        ns.Slash(word)
        T.eq(first(), "summer", "slash command")
        ns.Lookup.Toggle()
    end)
end)

T.test("cards: settings show the times that apply", function()
    withCards({ interval = 20, show = 0, reveal = 15 }, TWO, function()
        local before = #Stub.frames
        ns.Options.Register()
        ns.Options.Panel():Show()
        local sliders = {}
        for i = before + 1, #Stub.frames do
            local f = Stub.frames[i]
            if f._type == "Slider" and f.label then sliders[#sliders + 1] = f end
        end
        local n = #sliders
        local interval, show, reveal = sliders[n - 2], sliders[n - 1], sliders[n]
        local function set(slider, values, value)
            for i, v in ipairs(values) do
                if v == value then slider:GetScript("OnValueChanged")(slider, i) end
            end
        end
        local function delay(s) return ns.T.CARDS_REVEAL:format(ns.T.SECONDS:format(s)) end
        T.eq(reveal.label:GetText(), delay(10), "at the latest halfway")
        set(show, Cards.SHOW, 5)
        T.eq(reveal.label:GetText(), delay(2.5), "follows the display time")
        T.eq(show.label:GetText(), ns.T.CARDS_SHOW:format(ns.T.SECONDS:format(5)))
        set(show, Cards.SHOW, 30)
        T.eq(show.label:GetText(), ns.T.CARDS_SHOW_ALWAYS, "longer than the interval")
        set(interval, Cards.INTERVALS, 60)
        T.eq(show.label:GetText(), ns.T.CARDS_SHOW:format(ns.T.SECONDS:format(30)), "follows the interval")
        T.eq(reveal.label:GetText(), delay(15))
        T.eq(ns.db.cards.reveal, 15, "the chosen delay is kept")
    end)
end)

T.test("cards: closing, key binding and moving", function()
    withCards({ interval = 10 }, TWO, function(card)
        Stub.Tick(1)
        card.close:GetScript("OnClick")()
        T.eq(ns.db.cards.enabled, false)
        T.ok(not card:IsShown())
        Stub.Tick(20)
        T.ok(not card:IsShown(), "stays closed")
        EventRegistry:TriggerEvent("WowDict.Binding", "CARDS")
        Stub.Tick(0.1)
        T.ok(card:IsShown())
        Stub.Place(card, 300, 700, 260, 80)
        card:GetScript("OnDragStop")(card)
        T.eq(ns.db.cards.x, 300)
        T.eq(ns.db.cards.y, 700)
        T.eq(card._point[5], 700, "anchored by its top")
        card._l, card._t = nil, nil
    end)
end)

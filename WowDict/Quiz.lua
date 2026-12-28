local _, ns = ...

-- Quiz: asks for the translation of a word from the word list, with four
-- answers to choose from. A round asks each of its words once, then shows the
-- score and the words that were wrong; with enough words, the user first
-- picks how many. Words come in the flashcards' order (Wordbook.NextReview)
-- and the answer counts like one given there.
-- The wrong answers are translations of other listed words and of random
-- dictionary words, picked to look like the right one: WoW names next to WoW
-- names, the same part of speech, a similar difficulty.
local Dict, UI, Wordbook = ns.Dict, ns.UI, ns.Wordbook
local Quiz = {}
ns.Quiz = Quiz

local WIDTH, HEIGHT, PAD = 400, 392, 14
local OPTIONS = 4
-- Round lengths offered besides all words.
local COUNTS = { 5, 10, 20 }
local OPTIONS_TOP, OPTION_HEIGHT, OPTION_GAP = 168, 42, 4
-- Words considered for the wrong answers: from the word list, from the dictionaries.
local LISTED, RANDOM = 12, 24
-- Present in every client.
local RIGHT_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local WRONG_ICON = "Interface\\RaidFrame\\ReadyCheck-NotReady"

local frame
-- Word being asked (nil: none can be, or the round is over) and whether it was answered.
local key, answered = nil, false
-- This round: words answered (set), how many of them and how many right, the
-- wrong ones in order, whether it is over, and how many words it asks.
local done, asked, right, missed, finished = {}, 0, 0, {}, false
local length = 0
-- Round lengths to pick from while that is the question, else nil.
local choices

-- Answers ---------------------------------------------------------------------

-- A definition as an answer, without what would give it away: ECDICT's note
-- naming the base form ("( salute的过去式 )") and Wiktionary's gloss in the
-- game's language ("n. sea animal: кальмар").
local function answerText(def)
    def = def:gsub("[\t\r\n]+", " "):gsub("%(%s*[%a' %-]+的.-%)", "")
    if ns.TargetLanguage() ~= "enUS" then
        local translation = def:match("^.*: (.+)$")
        if translation then def = (def:match("^%a+%. ") or "") .. translation end
    end
    return (def:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function partOfSpeech(text)
    return text:match("^(%a+)%. ")
end

-- Adds the meanings in text (split at commas and semicolons) to set.
local function addSenses(set, text)
    text = ns.Text.Lower(text):gsub("%b()", ""):gsub("%b[]", "")
    text = text:gsub("；", ";"):gsub("，", ";"):gsub("、", ";"):gsub(" %+ ", ";")
    for sense in text:gmatch("[^,;]+") do
        sense = sense:gsub("^%s+", ""):gsub("^%a+%. ", ""):gsub("%s+$", "")
        if sense ~= "" then set[sense] = true end
    end
    return set
end

-- Whether text has one of the meanings in set.
local function clashes(set, text)
    for sense in pairs(addSenses({}, text)) do
        if set[sense] then return true end
    end
    return false
end

-- Translations without a letter of these languages are names left in English.
local NOT_LATIN = { zhCN = true, zhTW = true, koKR = true, jaJP = true, ruRU = true }

-- Same letters: names are looked up without their capitals and punctuation.
local function sameText(a, b)
    local function letters(s) return (ns.Text.Lower(s):gsub("[%s%p]", "")) end
    return letters(a) == letters(b)
end

-- What a word's answer looks like: { text, kind = "general", "names" or
-- "compound", pos = part of speech or kind of name, entry }. nil when it has
-- no translation, or one that is just the word itself (many names).
local function describe(word, entry)
    local e = entry or Dict.LookupEntryUnfiltered(word)
    if not e then return nil end
    if e.compound then
        local texts = {}
        for i, part in ipairs(e.parts) do
            local d = describe(part[1], part[2])
            if not d then return nil end
            texts[i] = d.text
        end
        local text = table.concat(texts, " + ")
        return { text = text, kind = "compound", pos = partOfSpeech(text), entry = e }
    end
    local def = e.defs[1]
    for _, d in ipairs(e.defs) do
        -- CC-CEDICT lists family names first.
        if not d:find("^surname ") then
            def = d
            break
        end
    end
    def = def and answerText(def)
    local text = def or e.official or e.wowWord or e.wow
    if text and not def and NOT_LATIN[ns.TargetLanguage()] and not text:find("[\128-\255]") then return nil end
    if not text or text == "" or sameText(text:gsub("^%a+%. ", ""), word) then return nil end
    if def then return { text = def, kind = "general", pos = partOfSpeech(def), entry = e } end
    return { text = text, kind = "names", pos = e.official and e.officialKind, entry = e }
end

-- Descriptions of random dictionary words (or WoW names) that could stand next
-- to answer, without the meanings in senses.
local function randomAnswers(answer, names, senses)
    local out = {}
    local compound = answer.kind == "compound"
    for _, k in ipairs(Dict.Random(compound and RANDOM * 2 or RANDOM, names, answer.entry.level)) do
        local d = describe(k)
        if d and not clashes(senses, d.text) then out[#out + 1] = d end
    end
    if not compound then return out end
    local joined = {}
    for i = 1, #out - 1, 2 do
        local text = out[i].text .. " + " .. out[i + 1].text
        joined[#joined + 1] = { text = text, kind = "compound", pos = partOfSpeech(text) }
    end
    return joined
end

local function shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

-- The answers to choose from for word, in random order: { { text, right } }.
local function buildOptions(word, answer)
    -- No answer may share a meaning with the word or with another answer.
    local senses, e = addSenses({}, answer.text), answer.entry
    for _, def in ipairs(e.defs) do addSenses(senses, answerText(def)) end
    for _, name in pairs({ e.official, e.wowWord, e.wow }) do addSenses(senses, name) end
    local options = { { text = answer.text, right = true } }
    -- Fills options up with the candidates most like the right answer.
    local function add(candidates)
        for _, c in ipairs(candidates) do
            c.score = (c.kind == answer.kind and 4 or 0) + (c.pos == answer.pos and 2 or 0)
                + (c.listed and 0.5 or 0) + math.random() * 1.5
        end
        table.sort(candidates, function(a, b) return a.score > b.score end)
        for _, c in ipairs(candidates) do
            if #options == OPTIONS then break end
            if not clashes(senses, c.text) then
                addSenses(senses, c.text)
                options[#options + 1] = { text = c.text, right = false }
            end
        end
    end

    local candidates = randomAnswers(answer, answer.kind == "names", senses)
    local listed = shuffle(Wordbook.List())
    for i = 1, math.min(#listed, LISTED) do
        local d = listed[i] ~= word and describe(listed[i])
        if d then
            d.listed = true
            candidates[#candidates + 1] = d
        end
    end
    add(candidates)
    -- Too few were usable: any dictionary word is better than no answer.
    if #options < OPTIONS then add(randomAnswers(answer, false, senses)) end
    return shuffle(options)
end

-- Window ----------------------------------------------------------------------

local function createOption(f, index)
    local b = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(WIDTH - 2 * PAD, OPTION_HEIGHT)
    b:SetPoint("TOPLEFT", PAD, -OPTIONS_TOP - (index - 1) * (OPTION_HEIGHT + OPTION_GAP))
    UI.Backdrop(b)
    b.label = b:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(b.label, 12)
    -- Anchored on all sides: longer text ends in "...".
    b.label:SetPoint("TOPLEFT", 10, -3)
    b.label:SetPoint("BOTTOMRIGHT", -30, 3)
    b.label:SetJustifyH("LEFT")
    b.label:SetJustifyV("MIDDLE")
    if b.label.SetWordWrap then b.label:SetWordWrap(true) end
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("RIGHT", -8, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 4, -4)
    hl:SetPoint("BOTTOMRIGHT", -4, 4)
    hl:SetColorTexture(1, 1, 1, 0.12)
    b:SetScript("OnClick", function()
        if choices then Quiz.Start(choices[index]) else Quiz.Answer(index) end
    end)
    return b
end

local function create()
    local f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    -- Below the dictionary window, which "Search" opens on top.
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    UI.Backdrop(f, 0.96)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)

    -- Each text below the one before it.
    local above
    local function text(size, maxLines)
        local fs = f:CreateFontString(nil, "ARTWORK")
        UI.ApplyFont(fs, size)
        fs:SetWidth(WIDTH - 2 * PAD)
        fs:SetJustifyH("LEFT")
        if fs.SetWordWrap then fs:SetWordWrap(true) end
        if fs.SetMaxLines then fs:SetMaxLines(maxLines) end
        if above then
            fs:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -4)
        else
            fs:SetPoint("TOPLEFT", PAD, -38)
        end
        above = fs
        return fs
    end
    f.title = f:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(f.title)
    f.title:SetTextColor(0.62, 0.62, 0.62)
    f.title:SetPoint("TOPLEFT", PAD, -12)
    f.word = text(18, 2)
    f.word:SetTextColor(1, 0.82, 0)
    f.phonetic = text(12, 1)
    f.phonetic:SetTextColor(0.62, 0.62, 0.62)
    f.context = text(12, 3)
    f.context:SetTextColor(0.75, 0.75, 0.75)

    -- Wrong words at the end of a round, in place of the answers.
    local content = CreateFrame("Frame", nil, f)
    content:SetSize(WIDTH - 2 * PAD - 18, 1)
    f.missed = content:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(f.missed, 12)
    f.missed:SetPoint("TOPLEFT")
    f.missed:SetWidth(content:GetWidth())
    f.missed:SetJustifyH("LEFT")
    if f.missed.SetWordWrap then f.missed:SetWordWrap(true) end
    f.scroll = UI.ScrollArea(f, content)
    f.scroll:SetPoint("TOPLEFT", PAD, -106)
    f.scroll:SetPoint("BOTTOMRIGHT", -PAD - 18, 42)
    f.scroll.content = content

    f.options = {}
    for i = 1, OPTIONS do f.options[i] = createOption(f, i) end

    f.score = f:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(f.score, 12)
    f.score:SetTextColor(0.75, 0.75, 0.75)
    f.score:SetPoint("BOTTOMLEFT", PAD, 14)
    f.next = UI.Button(f, ns.T.QUIZ_NEXT, 100)
    f.next:SetPoint("BOTTOMRIGHT", -PAD, 10)
    f.next:SetScript("OnClick", function() if finished then Quiz.Open() else Quiz.Next() end end)
    f.lookup = UI.Button(f, ns.T.TAB_SEARCH, 80)
    f.lookup:SetPoint("RIGHT", f.next, "LEFT", -6, 0)
    f.lookup:SetScript("OnClick", function() ns.Lookup.OpenWord(key) end)

    UI.CloseOnEscape(f)
    f:Hide()
    return f
end

-- Shows the score, and once answered which answers were right and wrong.
local function refresh(chosen)
    for i, b in ipairs(frame.options) do
        local mark = answered and b:IsShown() and (b.right or i == chosen)
        b.icon:SetShown(mark and true or false)
        if mark then b.icon:SetTexture(b.right and RIGHT_ICON or WRONG_ICON) end
        if mark and b.right then
            b.label:SetTextColor(0.25, 1, 0.25)
        elseif mark then
            b.label:SetTextColor(1, 0.4, 0.4)
        elseif answered then
            b.label:SetTextColor(0.5, 0.5, 0.5)
        else
            b.label:SetTextColor(1, 1, 1)
        end
    end
    frame.score:SetText(asked > 0 and not finished and ns.T.QUIZ_SCORE:format(right, asked) or "")
    frame.next:SetText(finished and ns.T.QUIZ_AGAIN or ns.T.QUIZ_NEXT)
    frame.next:SetShown(answered or finished)
    frame.lookup:SetShown(answered)
end

local function canAsk(word)
    return not done[word] and describe(word) ~= nil
end

-- Words left to ask.
local function countLeft()
    local n = 0
    for _, word in ipairs(Wordbook.List()) do
        if canAsk(word) then n = n + 1 end
    end
    return n
end

-- Fills the list of wrong words; empty until the round is over.
local function showMissed()
    local lines = {}
    if finished and #missed > 0 then
        lines[1] = UI.COLORS.GREY .. ns.T.QUIZ_MISSED .. "|r"
        for _, m in ipairs(missed) do
            lines[#lines + 1] = UI.COLORS.GOLD .. UI.Escape(m.word) .. "|r  " .. UI.Escape(m.text)
        end
    end
    frame.missed:SetText(table.concat(lines, "\n"))
    frame.scroll.content:SetHeight(#lines > 0 and frame.missed:GetStringHeight() or 1)
    frame.scroll.ScrollTo(0)
    frame.scroll.Sync()
end

-- Fills the window: the texts at the top and up to four options.
local function show(title, word, phonetic, context, options)
    frame.title:SetText(title)
    frame.word:SetText(word)
    frame.phonetic:SetText(phonetic)
    frame.context:SetText(context)
    for i, b in ipairs(frame.options) do
        local o = options[i]
        b.right, b.answer = o and o.right or false, o and o.text
        b.label:SetText(o and UI.Escape(o.text) or "")
        b:SetShown(o ~= nil)
    end
    showMissed()
    refresh()
end

-- Asks the next word of the round, or ends it.
function Quiz.Next()
    ns.EnsureDict()
    frame = frame or create()
    local T, db = ns.T, ns.db
    answered = false
    key = asked < length and Wordbook.NextReview(key, canAsk) or nil
    local answer = key and describe(key)
    local options = answer and buildOptions(key, answer) or {}
    -- No dictionary to take other answers from.
    if #options < 2 then key, options = nil, {} end
    finished = not key and asked > 0

    if key then
        local phonetic, context = answer.entry.phonetic, db.cards.context and Wordbook.Get(key).ctx
        show(("%s  %d / %d"):format(T.QUIZ, asked + 1, length), UI.Escape(key),
            phonetic and db.phonetic and UI.Escape("[" .. phonetic .. "]") or "", UI.Escape(context or ""), options)
    elseif finished then
        show(T.QUIZ, T.QUIZ_DONE, "", T.QUIZ_SCORE:format(right, asked), {})
    else
        show(T.QUIZ, "", "", Wordbook.Count() == 0 and T.WORDBOOK_EMPTY
            or ns.TargetLanguage() and T.NOT_FOUND or T.NO_TARGET, {})
    end
end
-- The user chose answer index. Only the first choice counts.
function Quiz.Answer(index)
    if not key or answered then return end
    answered = true
    local correct = frame.options[index].right
    done[key], asked = true, asked + 1
    if correct then
        right = right + 1
    else
        -- Not looked up again: its dictionary may have been turned off since.
        for _, b in ipairs(frame.options) do
            if b.right then missed[#missed + 1] = { word = key, text = b.answer } end
        end
    end
    Wordbook.MarkShown(key)
    Wordbook.Answer(key, correct)
    refresh(index)
end

-- Starts a round of count words.
function Quiz.Start(count)
    choices, length = nil, count
    Quiz.Next()
end

-- Begins a new round. Asks how many words it should have, unless the list has
-- no more than the shortest round.
local function newRound()
    ns.EnsureDict()
    frame = frame or create()
    done, asked, right, missed, finished = {}, 0, 0, {}, false
    -- A word left unanswered may come first again.
    key, answered = nil, false
    local total = countLeft()
    if total > COUNTS[1] then
        local options = {}
        choices = {}
        for _, n in ipairs(COUNTS) do
            if n < total then
                choices[#choices + 1], options[#options + 1] = n, { text = tostring(n) }
            end
        end
        choices[#choices + 1], options[#options + 1] = total, { text = ns.T.QUIZ_ALL:format(total) }
        show(ns.T.QUIZ, ns.T.QUIZ_COUNT, "", "", options)
    else
        Quiz.Start(total)
    end
end

-- Opens the window on a new round.
function Quiz.Open()
    -- The dictionary shows the answers.
    if ns.Lookup.IsShown() then ns.Lookup.Frame():Hide() end
    newRound()
    frame:Show()
end

function Quiz.Toggle()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        Quiz.Open()
    end
end

-- Wordbook.lua calls this after the word list changes: the word asked may be
-- gone, or there may be one to ask now. An answered word stays until "Next",
-- the result of a round until the next one.
function Quiz.OnWordbookChanged()
    if not (frame and frame:IsShown()) or finished then return end
    if not key then
        newRound()
        return
    end
    length = math.min(length, asked + countLeft())
    if not answered and not Wordbook.Has(key) then Quiz.Next() end
end
function Quiz.Frame() return frame end

-- Word being asked, or nil.
function Quiz.Word() return key end

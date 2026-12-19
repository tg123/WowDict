local T = ...
local Hit, Stub = T.ns.Hit, T.Stub

-- Fixed-width measure: one unit per byte.
local function mono(s) return #s end

T.test("hit: strip escapes keeps visible text", function()
    T.eq(Hit.StripEscapes("|cffff0000Red|r text"), "Red text")
    T.eq(Hit.StripEscapes("Loot |cffa335ee|Hitem:19019::|h[Thunderfury]|h|r now"), "Loot [Thunderfury] now")
    T.eq(Hit.StripEscapes("a |TInterface\\Icons\\x:0|t b"), "a \2 b")
    T.eq(Hit.StripEscapes("pipe || here|nnext"), "pipe | here\nnext")
    T.eq(Hit.StripEscapes("|Haction:SWING_DAMAGE:1|h|Hunit:Player-1:Me|hYour|h Melee hit "
        .. "|Hunit:Creature-2:Boar|h|cffff0000Thistle Boar|r|h 5 Physical.|h"),
        "Your Melee hit Thistle Boar 5 Physical.", "nested combat log links")
end)

T.test("hit: tokenize finds words with apostrophes and hyphens", function()
    local toks = Hit.Tokenize("Kill 10 Murloc\226\128\153s, frost-touched (ogres).")
    local words = {}
    for i, t in ipairs(toks) do words[i] = t.text end
    T.eq(table.concat(words, "|"), "Kill|Murloc's|frost-touched|ogres")
    T.eq(toks[1].s, 1)
    T.eq(toks[1].e, 4)
    local line = "Kill 10 Murloc\226\128\153s, frost-touched (ogres)."
    T.eq(line:sub(toks[4].s, toks[4].e), "ogres")
    T.eq(line:sub(toks[2].s, toks[2].e), "Murloc\226\128\153s", "offsets stay on original bytes")
end)

T.test("hit: non-space wrap splits overlong words between characters", function()
    local text = "abcdefghij k"
    local lines = Hit.Layout(text, 4, mono, true, true)
    local got = {}
    for i, l in ipairs(lines) do got[i] = text:sub(l.s, l.e) end
    T.eq(table.concat(got, "|"), "abcd|efgh|ij k")
    local utf = "\228\189\160\228\189\160" -- two 3-byte characters, width 3 each
    local u = Hit.Layout(utf, 4, mono, true, true)
    T.eq(#u, 2)
    T.eq(u[1].e, 3, "never splits inside a UTF-8 character")
end)

T.test("hit: layout wraps greedily at spaces and honours newlines", function()
    local text = "aaa bbb ccc\ndd"
    local lines = Hit.Layout(text, 7, mono, true)
    T.eq(#lines, 3)
    T.eq(text:sub(lines[1].s, lines[1].e), "aaa bbb")
    T.eq(text:sub(lines[2].s, lines[2].e), "ccc")
    T.eq(text:sub(lines[3].s, lines[3].e), "dd")
    local long = Hit.Layout("abcdefghij k", 4, mono, true)
    T.eq(#long, 2, "an overlong word gets its own line")
    T.eq(#Hit.Layout("aaa bbb ccc", 7, mono, false), 1)
end)

local function params(text, over)
    local p = {
        text = text, width = 20, height = nil, lineHeight = 10, spacing = 0,
        justifyH = "LEFT", justifyV = "TOP", wrap = true, measure = mono,
    }
    for k, v in pairs(over or {}) do p[k] = v end
    return p
end

T.test("hit: locate picks the word under the cursor", function()
    local p = params("the quick brown fox jumps over")
    -- line 1 "the quick brown fox" (19), line 2 "jumps over"
    local h = Hit.Locate(p, 5, 5)
    T.eq(h.tokens[h.index].text, "quick")
    T.eq(h.x1, 4)
    T.eq(h.x2, 9)
    h = Hit.Locate(p, 7, 15)
    T.eq(h.tokens[h.index].text, "over")
    T.eq(h.y1, 10)
    T.eq(Hit.Locate(p, 3.5, 5), nil, "space between words")
    T.eq(Hit.Locate(p, 1, 25), nil, "below the text")
end)

T.test("hit: locate respects justification", function()
    local h = Hit.Locate(params("abc def", { justifyH = "CENTER" }), 7, 5)
    -- width 20, line 7 -> left 6.5; "abc" spans 6.5..9.5
    T.eq(h.tokens[h.index].text, "abc")
    h = Hit.Locate(params("abc def", { justifyH = "RIGHT" }), 18, 5)
    T.eq(h.tokens[h.index].text, "def")
    h = Hit.Locate(params("abc", { justifyV = "MIDDLE", height = 30 }), 1, 15)
    T.eq(h.tokens[h.index].text, "abc")
    T.eq(Hit.Locate(params("abc", { justifyV = "MIDDLE", height = 30 }), 1, 5), nil)
end)

T.test("hit: FromFontString maps screen coordinates through the font", function()
    local parent = Stub.Place(Stub.New("Frame", nil, UIParent), 100, 500, 300, 100)
    local fs = parent:CreateFontString()
    fs:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText("|cffffffffSlay the|r murlocs")
    Stub.Place(fs, 100, 500, 50, 20) -- 5 units per char, 10 chars per line
    -- line 1 "Slay the", line 2 "murlocs"; cursor at x=110 (char 3 of line 2), y=485
    local hit = Hit.FromFontString(fs, 110, 485)
    T.eq(hit.tokens[hit.index].text, "murlocs")
    T.eq(hit.line, "murlocs")
    T.eq(hit.fullText, "Slay the murlocs")
    T.eq(hit.rect.left, 100)
    T.eq(hit.rect.top, 490)
    T.eq(Hit.FromFontString(fs, 90, 485), nil, "outside")
    fs._forbidden = true
    T.eq(Hit.FromFontString(fs, 110, 485), nil, "forbidden")
end)

T.test("hit: FromFontString uses the effective scale", function()
    local parent = Stub.Place(Stub.New("Frame", nil, UIParent), 0, 100, 100, 100)
    local fs = parent:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText("alpha beta")
    Stub.Place(fs, 0, 100, 100, 10)
    fs._scale = 2
    local hit = Hit.FromFontString(fs, 2 * 32, 2 * 95)
    T.eq(hit.tokens[hit.index].text, "beta")
end)

-- Ten numbered lines of four-letter words; 5 units per char, 20 chars per line.
local PARAGRAPH = {}
for i = 1, 10 do
    PARAGRAPH[i] = ("w%02da w%02db w%02dc w%02dd"):format(i, i, i, i)
end

local function paragraph(over, width)
    local parent = Stub.Place(Stub.New("Frame", nil, UIParent), 0, 500, 100, 200)
    local fs = parent:CreateFontString()
    fs:SetFont("x", 10, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText(table.concat(PARAGRAPH, " "))
    for k, v in pairs(over or {}) do fs[k] = v end
    Stub.Place(fs, 0, 500, width or 100, 0)
    fs._h = fs:GetStringHeight()
    return fs
end

T.test("hit: long text uses the client's line pitch", function()
    -- Lines advance by 9 while a single line measures 10: re-deriving the
    -- pitch drifts and returned the line above on long text.
    local fs = paragraph({ _lineGap = -1 })
    local words, tops = {}, {}
    for row = 1, 10 do
        local hit = Hit.FromFontString(fs, 2, 500 - (row - 1) * 9 - 1)
        words[row] = hit and hit.tokens[hit.index].text or "-"
        tops[row] = hit and hit.rect.top == 500 - (row - 1) * 9
    end
    T.eq(table.concat(words, " "), "w01a w02a w03a w04a w05a w06a w07a w08a w09a w10a")
    for row = 1, 10 do T.ok(tops[row], "highlight on row " .. row) end
    -- The last line is 10 tall although lines advance by 9: its bottom stays selectable.
    local hit = Hit.FromFontString(fs, 2, 500 - 90.5)
    T.eq(hit and hit.tokens[hit.index].text, "w10a", "bottom of the last line")
    T.ok(hit and hit.rect.bottom <= 500 - 90.5, "last line highlight covers the cursor")
    T.eq(Hit.FromFontString(fs, 2, 500 - 91.5), nil, "below the text")
end)

T.test("hit: layout follows the client's line breaks", function()
    -- Four words (95 units) fit our measured width of 97, but the client
    -- wraps at 94 and keeps three words per line.
    Stub.wrapSlack = 3
    local fs = paragraph(nil, 97)
    T.eq(fs:GetNumLines(), 14, "client line count")
    local hit = Hit.FromFontString(fs, 2, 500 - 13 * 10 - 1)
    T.eq(hit and hit.tokens[hit.index].text, "w10d", "last line starts where the client wrapped it")
    hit = Hit.FromFontString(fs, 2, 500 - 3 * 10 - 1)
    T.eq(hit and hit.tokens[hit.index].text, "w03b")
end)

-- Unit-width font (size 2): lines are 2 tall; the client wraps at width - slack.
local function unitText(text, width, slack)
    Stub.wrapSlack = slack
    local parent = Stub.Place(Stub.New("Frame", nil, UIParent), 0, 100, 100, 100)
    local fs = parent:CreateFontString()
    fs:SetFont("x", 2, "")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    fs:SetText(text)
    Stub.Place(fs, 0, 100, width, 0)
    fs._h = fs:GetStringHeight()
    local function word(row, x)
        local hit = Hit.FromFontString(fs, x, 100 - (row - 1) * 2 - 1)
        return hit and hit.tokens[hit.index].text
    end
    return fs, word
end

T.test("hit: same line count at another width is not the client's layout", function()
    -- Client (width 7): aaaa | bbbb cc | ddd | eeee f. A narrower guess of
    -- ours also yields four lines but ends with "ddd eeee | f".
    local fs, word = unitText("aaaa bbbb cc ddd eeee f", 10, 3)
    T.eq(fs:GetNumLines(), 4)
    T.eq(word(3, 1), "ddd")
    T.eq(word(4, 1), "eeee", "client's last line starts with eeee")
    T.eq(word(4, 5.5), "f")
end)

T.test("hit: matching line counts can still break differently", function()
    -- Ours (width 12): aaaa bbbbbbb | cc ddddddddd | e
    -- Client (width 11): aaaa | bbbbbbb cc | ddddddddd e
    local fs, word = unitText("aaaa bbbbbbb cc ddddddddd e", 12, 1)
    T.eq(fs:GetNumLines(), 3)
    T.eq(word(1, 6), nil, "nothing after aaaa on the first line")
    T.eq(word(2, 1), "bbbbbbb")
    T.eq(word(3, 1), "ddddddddd")
    T.eq(word(3, 10.5), "e")
end)

T.test("hit: client breaks honour newlines and blank lines", function()
    local _, word = unitText("aaaa bbbb\n\ncc dd ee", 8, 2)
    -- aaaa | bbbb | (blank) | cc dd | ee
    T.eq(word(2, 1), "bbbb")
    T.eq(word(3, 1), nil)
    T.eq(word(4, 4), "dd")
    T.eq(word(5, 1), "ee")
end)

T.test("hit: secret values are ignored", function()
    local parent = Stub.Place(Stub.New("Frame", nil, UIParent), 0, 100, 100, 100)
    local fs = parent:CreateFontString()
    fs:SetText("secret")
    Stub.Place(fs, 0, 100, 100, 10)
    issecretvalue = function(v) return v == "secret" end
    local hit = Hit.FromFontString(fs, 5, 95)
    issecretvalue = nil
    T.eq(hit, nil)
end)

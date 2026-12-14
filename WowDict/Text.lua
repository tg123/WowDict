local _, ns = ...

-- UTF-8 text helpers mirroring tools/textnorm.py (same case table and
-- punctuation ranges via TextData.lua), so in-game keys match built keys.
local D = ns.TextData
local Text = {}
ns.Text = Text

local CHAR = "[%z\1-\127\194-\244][\128-\191]*"
local RSQUO = "\226\128\153" -- ’

local function codepoint(ch)
    local b1, b2, b3, b4 = ch:byte(1, 4)
    if not b2 then return b1 end
    if b1 < 0xE0 then return (b1 - 0xC0) * 64 + (b2 - 0x80) end
    if b1 < 0xF0 then return ((b1 - 0xE0) * 64 + (b2 - 0x80)) * 64 + (b3 - 0x80) end
    return (((b1 - 0xF0) * 64 + (b2 - 0x80)) * 64 + (b3 - 0x80)) * 64 + (b4 - 0x80)
end
Text.Codepoint = codepoint

function Text.IsPunct(ch)
    local cp = codepoint(ch)
    for _, r in ipairs(D.PUNCT) do
        if cp >= r[1] and cp <= r[2] then return true end
    end
    return false
end

function Text.IsWordChar(ch)
    if #ch == 1 then return ch:find("^[%w'%-]$") ~= nil end
    return ch == RSQUO or not Text.IsPunct(ch)
end

function Text.IsLetter(ch)
    if #ch == 1 then return ch:find("^%a$") ~= nil end
    return ch ~= RSQUO and not Text.IsPunct(ch)
end

function Text.IsCJK(ch)
    local cp = codepoint(ch)
    return (cp >= 0x3400 and cp <= 0x9FFF) or (cp >= 0xF900 and cp <= 0xFAFF) or (cp >= 0x20000 and cp <= 0x2FFFF)
end

-- Iterates characters: for start, ch in Text.Chars(s) do ... end
function Text.Chars(s)
    local pos = 1
    return function()
        if pos > #s then return nil end
        local a, b = s:find(CHAR, pos)
        if not a then return nil end
        pos = b + 1
        return a, s:sub(a, b)
    end
end

function Text.Lower(s)
    return (s:lower():gsub("[\192-\223][\128-\191]", D.CASE))
end

local TRIM = { ["'"] = true, ["-"] = true, [RSQUO] = true }

-- Word tokens of a line: { {s=, e=, text=}, ... } with byte offsets.
-- Runs of word characters, trimmed of ' ’ - at both ends, containing a letter.
function Text.Tokenize(line)
    local tokens = {}
    local chars = {}
    local function flush()
        local i, j = 1, #chars
        while i <= j and TRIM[chars[i][2]] do i = i + 1 end
        while j >= i and TRIM[chars[j][2]] do j = j - 1 end
        if i <= j then
            local parts, letter = {}, false
            for k = i, j do
                parts[#parts + 1] = chars[k][2]
                letter = letter or Text.IsLetter(chars[k][2])
            end
            if letter then
                local last = chars[j]
                tokens[#tokens + 1] = {
                    s = chars[i][1], e = last[1] + #last[2] - 1,
                    text = (table.concat(parts):gsub(RSQUO, "'")),
                }
            end
        end
        chars = {}
    end
    for start, ch in Text.Chars(line) do
        if Text.IsWordChar(ch) then
            chars[#chars + 1] = { start, ch }
        elseif #chars > 0 then
            flush()
        end
    end
    if #chars > 0 then flush() end
    return tokens
end

-- Generic normalisation (non-English locales): apostrophes, lowercase,
-- strip non-letters (except digits) at both ends.
function Text.Normalize(word)
    if type(word) ~= "string" then return nil end
    word = Text.Lower((word:gsub(RSQUO, "'"):gsub("\226\128\152", "'"):gsub("`", "'")))
    local chars = {}
    for _, ch in Text.Chars(word) do chars[#chars + 1] = ch end
    local function keep(ch) return Text.IsLetter(ch) or ch:find("^%d$") ~= nil end
    local i, j = 1, #chars
    while i <= j and not keep(chars[i]) do i = i + 1 end
    while j >= i and not keep(chars[j]) do j = j - 1 end
    if i > j then return nil end
    return table.concat(chars, "", i, j)
end

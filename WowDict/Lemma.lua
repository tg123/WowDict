local _, ns = ...

-- Normalization and rule-based lemmatization. tools/build_dict.py mirrors
-- Candidates() so it only emits redirects for irregular forms (went -> go).
local Lemma = {}
ns.Lemma = Lemma

local APOSTROPHES = { "\226\128\153", "\226\128\152", "`" } -- ’ ‘ `

function Lemma.Normalize(word)
    if type(word) ~= "string" then return nil end
    for _, a in ipairs(APOSTROPHES) do
        word = word:gsub(a, "'")
    end
    word = word:lower()
    word = word:gsub("[\128-\255]", "")
    word = word:gsub("^[^%a]+", ""):gsub("[^%a%.]+$", "")
    -- Keep a trailing dot only for abbreviations like "e.g."
    if not word:find("%a%.%a") then
        word = word:gsub("%.+$", "")
    end
    if word == "" then return nil end
    return word
end

local function endswith(s, suffix)
    return #s > #suffix and s:sub(-#suffix) == suffix
end

local VOWELS = { a = true, e = true, i = true, o = true, u = true }

-- Ordered list of lookup keys for a normalized word, most likely first.
function Lemma.Candidates(w)
    local out, seen = {}, {}
    local function add(x)
        if x and #x >= 2 and not seen[x] then
            seen[x] = true
            out[#out + 1] = x
        end
    end
    local function undouble(x)
        local n = #x
        if n >= 3 then
            local a, b = x:sub(n, n), x:sub(n - 1, n - 1)
            if a == b and not VOWELS[a] then
                add(x:sub(1, n - 1))
            end
        end
    end

    seen[w] = true
    out[1] = w

    local s = w
    if endswith(s, "'s") then
        s = s:sub(1, -3)
        add(s)
    elseif endswith(s, "'") then
        s = s:sub(1, -2)
        add(s)
    end

    if endswith(s, "ies") and #s > 4 then add(s:sub(1, -4) .. "y") end
    if endswith(s, "ves") then
        add(s:sub(1, -4) .. "f")
        add(s:sub(1, -4) .. "fe")
    end
    if endswith(s, "es") then add(s:sub(1, -3)) end
    if endswith(s, "s") and not endswith(s, "ss") then add(s:sub(1, -2)) end
    if endswith(s, "ied") then add(s:sub(1, -4) .. "y") end
    if endswith(s, "ed") then
        add(s:sub(1, -3))
        add(s:sub(1, -2))
        undouble(s:sub(1, -3))
    end
    if endswith(s, "ing") then
        local stem = s:sub(1, -4)
        add(stem)
        add(stem .. "e")
        undouble(stem)
        if endswith(stem, "y") then add(stem:sub(1, -2) .. "ie") end
    end
    if endswith(s, "ier") then add(s:sub(1, -4) .. "y") end
    if endswith(s, "iest") then add(s:sub(1, -5) .. "y") end
    if endswith(s, "er") then
        add(s:sub(1, -3))
        add(s:sub(1, -2))
        undouble(s:sub(1, -3))
    end
    if endswith(s, "est") then
        add(s:sub(1, -4))
        add(s:sub(1, -3))
        undouble(s:sub(1, -4))
    end
    if endswith(s, "ily") then add(s:sub(1, -4) .. "y") end
    if endswith(s, "ly") then add(s:sub(1, -3)) end
    if endswith(s, "men") then add(s:sub(1, -4) .. "man") end
    return out
end

-- Lemmatizers per source language. Only English has inflection rules so far;
-- other languages are matched as written (lowercased).
local function genericNormalize(word)
    if type(word) ~= "string" then return nil end
    word = word:gsub("\226\128\153", "'"):lower()
    word = word:gsub("^[%p%s]+", ""):gsub("[%p%s]+$", "")
    if word == "" then return nil end
    return word
end

local GENERIC = {
    Normalize = genericNormalize,
    Candidates = function(w) return { w } end,
}
local BY_LOCALE = { enUS = Lemma, enGB = Lemma }

function Lemma.For(locale)
    return BY_LOCALE[locale] or GENERIC
end
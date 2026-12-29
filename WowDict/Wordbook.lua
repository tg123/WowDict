local _, ns = ...

-- Word list: hovering a word for a couple of seconds adds it, and so does
-- the star next to a word in the dictionary window. Exports as CSV (word,
-- translation, context) and imports the same or a plain list of words. Stored per game-text language:
-- WowDictDB.wordList[source][key] = { t = time added, n = hover lookups, ctx = sentence it was found in,
--   s = time last reviewed, b = how well it is known (0..MAX_KNOWN, nil = 0) } (Cards.lua, Quiz.lua).
local Wordbook = {}
ns.Wordbook = Wordbook

local MAX_CONTEXT = 200
local MAX_KNOWN = 5

-- Seconds since the epoch, strictly increasing so recent-first order is stable.
local last = 0
local function now()
    local t = time and time() or 0
    if t <= last then t = last + 0.001 end
    last = t
    return t
end

local function words()
    local db = ns.db
    if not db then return nil end
    if type(db.wordList) ~= "table" then db.wordList = {} end
    local src = ns.SourceLanguage()
    db.wordList[src] = db.wordList[src] or {}
    return db.wordList[src]
end

local function cleanContext(text)
    if type(text) ~= "string" then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " ")
    text = text:gsub("^ ", ""):gsub(" $", "")
    if #text > MAX_CONTEXT then
        -- Cut on a character boundary.
        text = text:sub(1, MAX_CONTEXT):gsub("[\192-\255][\128-\191]*$", "") .. "…"
    end
    return text ~= "" and text or nil
end

-- A word looked up on its own (on its flashcard, in a list) keeps the sentence it already has.
local function setContext(w, key, context)
    context = cleanContext(context)
    if context and not (w.ctx and ns.Text.Lower(context) == key) then w.ctx = context end
end

-- Lookup.lua, Cards.lua and Quiz.lua load after this file.
local function changed()
    if ns.Lookup then ns.Lookup.OnWordbookChanged() end
    if ns.Cards then ns.Cards.OnWordbookChanged() end
    if ns.Quiz then ns.Quiz.OnWordbookChanged() end
end

-- Adds key with the text it was found in. Returns true when it was not in the list yet.
function Wordbook.Add(key, context)
    local list = words()
    if not list or type(key) ~= "string" or key == "" then return false end
    local w = list[key]
    local added = w == nil
    if added then
        w = { t = now(), n = 0 }
        list[key] = w
    end
    setContext(w, key, context)
    changed()
    return added
end

-- A hover lookup of key (dwell): adds it if needed and counts the lookup.
-- Returns true when it was not in the list yet.
function Wordbook.Seen(key, context)
    local list = words()
    if not list or type(key) ~= "string" or key == "" then return false end
    local added = list[key] == nil
    if added then list[key] = { t = now(), n = 0 } end
    local w = list[key]
    w.n = (w.n or 0) + 1
    -- Looked up again: not that well known after all.
    if (w.b or 0) > 0 then w.b = w.b - 1 end
    setContext(w, key, context)
    changed()
    return added
end

function Wordbook.Remove(key)
    local list = words()
    if list and key then list[key] = nil end
    changed()
end

function Wordbook.Get(key)
    local list = words()
    return list and key and list[key] or nil
end

function Wordbook.Has(key)
    return Wordbook.Get(key) ~= nil
end

function Wordbook.Toggle(key)
    if Wordbook.Has(key) then
        Wordbook.Remove(key)
        return false
    end
    Wordbook.Add(key)
    return true
end

function Wordbook.Count()
    local n = 0
    for _ in pairs(words() or {}) do n = n + 1 end
    return n
end

-- Keys containing filter (any case), most recently added first.
function Wordbook.List(filter)
    local list = words() or {}
    local lower = ns.Text.Lower
    filter = filter and filter ~= "" and lower(filter) or nil
    local out = {}
    for k in pairs(list) do
        if not filter or lower(k):find(filter, 1, true) then out[#out + 1] = k end
    end
    table.sort(out, function(a, b)
        local x, y = list[a].t or 0, list[b].t or 0
        if x ~= y then return x > y end
        return a < b
    end)
    return out
end

-- Review (flashcards and quiz) --------------------------------------------------

-- Next word to review, never current unless it is the only one. Words not
-- shown yet come first, newest first; then the one waiting longest, where
-- each step of knowing a word makes its wait count half as much.
-- accept(key), when given, says whether a word can be reviewed.
function Wordbook.NextReview(current, accept)
    local list = words() or {}
    local clock = math.max(time and time() or 0, last)
    local best, bestWait
    for k, w in pairs(list) do
        if k ~= current then
            local wait = w.s and math.max(0, clock - w.s) / 2 ^ (w.b or 0) or math.huge
            local better = not best or wait > bestWait
            if best and wait == bestWait then
                local a, b = w.t or 0, list[best].t or 0
                better = a > b or (a == b and k < best)
            end
            if better and (not accept or accept(k)) then best, bestWait = k, wait end
        end
    end
    if not best and current and list[current] and (not accept or accept(current)) then best = current end
    return best
end

function Wordbook.MarkShown(key)
    local w = Wordbook.Get(key)
    if w then w.s = now() end
end

-- The user's answer: known words come up less and less, others as often as new ones.
function Wordbook.Answer(key, known)
    local w = Wordbook.Get(key)
    if w then w.b = known and math.min(MAX_KNOWN, (w.b or 0) + 1) or nil end
end

-- What gets a leading ' in an export. Text that already has one before a
-- formula gets another, so that Import can take exactly one away.
local FORMULA = "^'*%s*[=+@%-]"

-- One CSV field: quoted, quotes doubled, on one line. Cells that a
-- spreadsheet would read as a formula (context can come from other
-- players' chat) get a leading ' so they stay literal text.
local function field(s)
    s = s:gsub("[\t\r\n]+", " ")
    if s:find(FORMULA) then s = "'" .. s end
    return '"' .. s:gsub('"', '""') .. '"'
end

local function oneLine(s)
    return (s:gsub("[\t\r\n]+", " "))
end

-- Meanings of key (a list, WoW names first) and its pronunciation or nil,
-- ignoring difficulty: the user chose this word.
function Wordbook.Meanings(key)
    local e = ns.Dict.LookupEntryUnfiltered(key)
    local lines = {}
    if not e then return lines end
    if e.compound then
        for _, part in ipairs(e.parts) do
            lines[#lines + 1] = oneLine(part[1] .. ": " .. ns.UI.ShortText(part[2]))
        end
        return lines
    end
    -- Not ipairs: any of these may be nil.
    local names = { e.official, e.wowWord, e.wow }
    for i = 1, 3 do
        if names[i] then lines[#lines + 1] = oneLine(names[i]) end
    end
    for _, d in ipairs(e.defs or {}) do lines[#lines + 1] = oneLine(d) end
    return lines, e.phonetic and oneLine(e.phonetic)
end

-- Pronunciation and meanings on one line, separated by "; ".
function Wordbook.Translation(key)
    local lines, phonetic = Wordbook.Meanings(key)
    if phonetic then table.insert(lines, 1, "[" .. phonetic .. "]") end
    return table.concat(lines, "; ")
end

-- Export text: CSV, one word per line: word, translation, context.
-- (Not tab-separated: WoW's edit box cannot display tabs.)
function Wordbook.Export(keys)
    ns.EnsureDict()
    local out = {}
    for _, k in ipairs(keys or Wordbook.List()) do
        local w = Wordbook.Get(k)
        out[#out + 1] = field(k) .. "," .. field(Wordbook.Translation(k)) .. "," .. field(w and w.ctx or "")
    end
    return table.concat(out, "\n") .. "\n"
end

-- Splits CSV text into { word =, context =, raw = } per line that is not
-- blank. Quoted fields may span lines. The first separator after the word
-- (comma, semicolon or tab) counts for the whole line.
local function parse(text)
    local rows, pos = {}, 1
    while pos <= #text do
        local fields, start, sep = {}, pos, nil
        repeat
            local value
            -- Spaces only: a tab here is the separator after an empty field.
            local open = text:match("^ *\"()", pos)
            if open then
                local init = open
                while true do
                    local q = text:find('"', init, true)
                    if not q then
                        -- Never closed: a stray quote, not a quoted field.
                        open = nil
                        break
                    elseif text:sub(q + 1, q + 1) == '"' then
                        init = q + 2
                    else
                        value, pos = text:sub(open, q - 1):gsub('""', '"'), q + 1
                        break
                    end
                end
            end
            local rest = text:match("^[^\n" .. (sep or ",;\t") .. "]*", pos)
            fields[#fields + 1] = open and value or rest
            pos = pos + #rest
            local c = text:sub(pos, pos)
            pos = pos + 1
            if c ~= "" and c ~= "\n" then sep = c end
        until c == "" or c == "\n"
        local raw = text:sub(start, pos - 1):gsub("\n$", "")
        if raw:find("%S") then rows[#rows + 1] = { word = fields[1], context = fields[3], raw = raw } end
    end
    return rows
end

-- Word list key of a word or phrase: as listed, else the one hovering it
-- gives; nil when the dictionaries do not have it.
local function keyFor(word)
    local norm = ns.Lemma.For(ns.SourceLanguage()).Normalize(word)
    if not norm then return nil end
    if Wordbook.Has(norm) then return norm end
    local e
    if norm:find("%s") then
        e = ns.Dict.GetUnfiltered(norm)
        if not e then
            local tokens = {}
            for i, t in ipairs(ns.Text.Tokenize(word)) do tokens[i] = t.text end
            e = ns.Dict.GetUnfiltered(ns.Dict.PhraseKey(tokens, 1, #tokens))
        end
    else
        e = ns.Dict.LookupEntryUnfiltered(norm)
    end
    return e and (e.compound and e.form or e.lemma or e.key)
end

-- Adds the words of text: what Export gives, or one word per line. Meanings
-- come from the dictionaries, so the translation column is ignored. Words
-- already listed keep their sentence and review progress. Returns how many
-- were added, how many were already listed, and the lines whose word is not
-- in the dictionaries; nil without a dictionary.
function Wordbook.Import(text)
    local list = words()
    if not list or not ns.EnsureDict() then return nil end
    text = text:gsub("^\239\187\191", ""):gsub("\r\n?", "\n")
    local found, seen, unknown = {}, {}, {}
    for _, row in ipairs(parse(text)) do
        local key = keyFor(row.word)
        if not key then
            unknown[#unknown + 1] = row.raw
        else
            local context = row.context
            -- Without the ' that Export added.
            if context and context:sub(1, 1) == "'" and context:find(FORMULA, 2) then context = context:sub(2) end
            context = cleanContext(context)
            if not seen[key] then
                seen[key] = { key = key }
                found[#found + 1] = seen[key]
            end
            seen[key].context = seen[key].context or context
        end
    end
    local added = 0
    -- The first line is the most recent word, as in Export.
    for i = #found, 1, -1 do
        local key, w = found[i].key, list[found[i].key]
        if not w then
            w = { t = now(), n = 0 }
            list[key] = w
            added = added + 1
        end
        w.ctx = w.ctx or found[i].context
    end
    if #found > 0 then changed() end
    return added, #found - added, unknown
end

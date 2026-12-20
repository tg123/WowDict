local _, ns = ...

-- Word list: words the user dwells on while hovering are counted
-- automatically, and words starred in the dictionary window are the ones to
-- learn. The list exports as CSV: word, translation, context.
-- Stored per game-text language: WowDictDB.wordbook[source][key] =
-- { n = times looked up, star = true|nil, ctx = last sentence, t = time }.
local Wordbook = {}
ns.Wordbook = Wordbook

local MAX_WORDS = 1000
local MAX_CONTEXT = 200

local function now()
    return time and time() or 0
end

local function words()
    local db = ns.db
    if not db then return nil end
    if type(db.wordbook) ~= "table" then db.wordbook = {} end
    local src = ns.SourceLanguage()
    db.wordbook[src] = db.wordbook[src] or {}
    return db.wordbook[src]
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

-- Drops the least looked-up unstarred words beyond MAX_WORDS.
local function prune(list)
    local count, victims = 0, {}
    for k, w in pairs(list) do
        count = count + 1
        if not w.star then victims[#victims + 1] = k end
    end
    if count <= MAX_WORDS then return end
    table.sort(victims, function(a, b)
        local x, y = list[a], list[b]
        if x.n ~= y.n then return x.n < y.n end
        if (x.t or 0) ~= (y.t or 0) then return (x.t or 0) < (y.t or 0) end
        return a < b
    end)
    for i = 1, math.min(#victims, count - MAX_WORDS) do list[victims[i]] = nil end
end

-- Counts one lookup of key, remembering the text it was found in.
function Wordbook.Record(key, context)
    local list = words()
    if not list or type(key) ~= "string" or key == "" then return end
    local w = list[key]
    if not w then
        w = { n = 0 }
        list[key] = w
    end
    w.n = w.n + 1
    w.t = now()
    w.ctx = cleanContext(context) or w.ctx
    if w.n == 1 then prune(list) end
    -- Lookup.lua loads after this file.
    if ns.Lookup then ns.Lookup.OnWordbookChanged() end
end

function Wordbook.Get(key)
    local list = words()
    return list and key and list[key] or nil
end

function Wordbook.IsStarred(key)
    local w = Wordbook.Get(key)
    return w ~= nil and w.star == true
end

function Wordbook.SetStarred(key, on)
    local list = words()
    if not list or type(key) ~= "string" or key == "" then return end
    local w = list[key]
    if on then
        if not w then
            w = { n = 0, t = now() }
            list[key] = w
        end
        w.star = true
    elseif w then
        w.star = nil
    end
end

function Wordbook.ToggleStar(key)
    local on = not Wordbook.IsStarred(key)
    Wordbook.SetStarred(key, on)
    return on
end

function Wordbook.Remove(key)
    local list = words()
    if list and key then list[key] = nil end
end

function Wordbook.Count()
    local n = 0
    for _ in pairs(words() or {}) do n = n + 1 end
    return n
end

-- Keys containing filter (any case): starred first, then most looked up, then most recent.
function Wordbook.List(filter)
    local list = words() or {}
    filter = filter and filter ~= "" and filter:lower() or nil
    local out = {}
    for k in pairs(list) do
        if not filter or k:lower():find(filter, 1, true) then out[#out + 1] = k end
    end
    table.sort(out, function(a, b)
        local x, y = list[a], list[b]
        if (x.star or false) ~= (y.star or false) then return x.star == true end
        if x.n ~= y.n then return x.n > y.n end
        if (x.t or 0) ~= (y.t or 0) then return (x.t or 0) > (y.t or 0) end
        return a < b
    end)
    return out
end

-- Words to export: the starred ones, or every word when none is starred.
function Wordbook.ExportKeys()
    local starred, all = {}, Wordbook.List()
    for _, k in ipairs(all) do
        if Wordbook.IsStarred(k) then starred[#starred + 1] = k end
    end
    return #starred > 0 and starred or all
end

-- One field of a tab-separated line.
-- One CSV field: quoted, quotes doubled, on one line.
local function field(s)
    return '"' .. s:gsub("[\t\r\n]+", " "):gsub('"', '""') .. '"'
end

local function oneLine(s)
    return (s:gsub("[\t\r\n]+", " "))
end

-- Translation of key on one line (meanings separated by "; "), ignoring
-- difficulty: the user chose this word.
function Wordbook.Translation(key)
    local Dict = ns.Dict
    local e = Dict.GetUnfiltered(key)
    if not e or e.untranslatedWow then e = Dict.LookupWord(key) or e end
    if not e then return "" end
    local lines = {}
    if e.phonetic then lines[#lines + 1] = "[" .. oneLine(e.phonetic) .. "]" end
    for _, s in ipairs({ e.official, e.wowWord, e.wow }) do
        if s then lines[#lines + 1] = oneLine(s) end
    end
    for _, d in ipairs(e.defs or {}) do lines[#lines + 1] = oneLine(d) end
    return table.concat(lines, "; ")
end

-- Export text: CSV, one word per line: word, translation, context.
-- (Not tab-separated: WoW's edit box cannot display tabs.)
function Wordbook.Export(keys)
    ns.EnsureDict()
    local out = {}
    for _, k in ipairs(keys or Wordbook.ExportKeys()) do
        local w = Wordbook.Get(k)
        out[#out + 1] = field(k) .. "," .. field(Wordbook.Translation(k)) .. "," .. field(w and w.ctx or "")
    end
    return table.concat(out, "\n") .. "\n"
end

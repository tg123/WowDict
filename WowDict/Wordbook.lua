local _, ns = ...

-- Word list: hovering a word for a couple of seconds adds it, and so does
-- the star next to a word in the dictionary window. Exports as CSV: word,
-- translation, context. Stored per game-text language:
-- WowDictDB.wordList[source][key] = { t = time added, n = hover lookups, ctx = sentence it was found in }.
local Wordbook = {}
ns.Wordbook = Wordbook

local MAX_CONTEXT = 200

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
    w.ctx = cleanContext(context) or w.ctx
    -- Lookup.lua loads after this file.
    if ns.Lookup then ns.Lookup.OnWordbookChanged() end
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
    w.ctx = cleanContext(context) or w.ctx
    if ns.Lookup then ns.Lookup.OnWordbookChanged() end
    return added
end

function Wordbook.Remove(key)
    local list = words()
    if list and key then list[key] = nil end
    if ns.Lookup then ns.Lookup.OnWordbookChanged() end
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
-- One CSV field: quoted, quotes doubled, on one line. Cells that a
-- spreadsheet would read as a formula (context can come from other
-- players' chat) get a leading ' so they stay literal text.
local function field(s)
    s = s:gsub("[\t\r\n]+", " ")
    if s:find("^%s*[=+@%-]") then s = "'" .. s end
    return '"' .. s:gsub('"', '""') .. '"'
end

local function oneLine(s)
    return (s:gsub("[\t\r\n]+", " "))
end

-- Translation of key on one line (meanings separated by "; "), ignoring
-- difficulty: the user chose this word.
function Wordbook.Translation(key)
    local Dict = ns.Dict
    local e = Dict.GetUnfiltered(key)
    if not e or e.untranslatedWow then e = Dict.LookupWordUnfiltered(key) or e end
    if not e then return "" end
    local lines = {}
    if e.phonetic then lines[#lines + 1] = "[" .. oneLine(e.phonetic) .. "]" end
    -- Not ipairs: any of these may be nil.
    local names = { e.official, e.wowWord, e.wow }
    for i = 1, 3 do
        if names[i] then lines[#lines + 1] = oneLine(names[i]) end
    end
    for _, d in ipairs(e.defs or {}) do lines[#lines + 1] = oneLine(d) end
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

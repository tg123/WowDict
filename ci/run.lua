-- Offline test runner:  luajit ci/run.lua [filter]   (or lua5.1)
-- Loads the WoW stubs, the addon files in TOC order, then tests/*.lua.

local root = (arg[0]:match("^(.-)[/\\]ci[/\\][^/\\]+$") or ".")
package.path = root .. "/?.lua;" .. package.path

dofile(root .. "/ci/wow_stubs.lua")

local function tocFiles(path)
    -- Files in the #@debug@ block (in-game tests) are skipped, as in release builds.
    local files, debug = {}, false
    for line in io.lines(path) do
        line = line:gsub("\r", "")
        if line:find("^#@debug@") then debug = true
        elseif line:find("^#@end%-debug@") then debug = false
        elseif line ~= "" and not debug and not line:find("^#") then files[#files + 1] = line end
    end
    return files
end

local function tocMeta(path)
    local meta = {}
    for line in io.lines(path) do
        local k, v = line:gsub("\r", ""):match("^## ([%w%-]+):%s*(.-)%s*$")
        if k then meta[k] = v end
    end
    return meta
end

local function loadAddon(dir, name, ns)
    for _, file in ipairs(tocFiles(root .. "/" .. dir .. "/" .. name .. ".toc")) do
        local chunk, err = loadfile(root .. "/" .. dir .. "/" .. file)
        if not chunk then error(err) end
        chunk(name, ns)
    end
    return ns
end

-- Installed dictionary packs, exposed through the C_AddOns stubs.
Stub.baseline = {}
for k in pairs(_G) do Stub.baseline[k] = true end
Stub.baseline.Stub, Stub.baseline.PACKS = true, true
-- Every WowDict_* pack folder next to the addon (built locally or in CI;
-- data tests skip when there are none).
local function listPacks()
    local out = {}
    local cmd = package.config:sub(1, 1) == "\\"
        and ('dir /b /ad "' .. root:gsub("/", "\\") .. '\\WowDict_*" 2>nul')
        or ('ls -1d "' .. root .. '"/WowDict_*/ 2>/dev/null')
    local p = io.popen(cmd)
    if p then
        for line in p:lines() do
            local name = line:gsub("[/\\]+$", ""):match("([^/\\]+)$")
            local toc = name and io.open(root .. "/" .. name .. "/" .. name .. ".toc")
            if toc then
                toc:close()
                out[#out + 1] = name
            end
        end
        p:close()
    end
    table.sort(out)
    return out
end
local PACKS = listPacks()
Stub.packs = PACKS
local packMeta = {}
for i, id in ipairs(PACKS) do packMeta[i] = tocMeta(root .. "/" .. id .. "/" .. id .. ".toc") end
C_AddOns.GetNumAddOns = function() return Stub.installPacks and #PACKS or 0 end
-- Like the game for load-on-demand addons that are not loaded yet.
C_AddOns.GetAddOnInfo = function(i) return PACKS[i], PACKS[i], "", false, "DEMAND_LOADED" end
C_AddOns.GetAddOnMetadata = function(i, field) return packMeta[i] and packMeta[i][field] end
Stub.installPacks = true

-- Packs load through C_AddOns.LoadAddOn like in game.
Stub.loadAddOn = function(name)
    for _, id in ipairs(PACKS) do
        if id == name then
            local ok, err = pcall(loadAddon, id, id, {})
            if not ok then return false, err end
            return true
        end
    end
    return false, "MISSING"
end

local ns = loadAddon("WowDict", "WowDict", {})

Stub.Fire("ADDON_LOADED", "WowDict")
-- Globals the addon defined while loading (compared with the baseline).
Stub.addonGlobals = {}
for k in pairs(_G) do
    if not Stub.baseline[k] then Stub.addonGlobals[#Stub.addonGlobals + 1] = k end
end
table.sort(Stub.addonGlobals)

-- Tiny test framework ---------------------------------------------------------
local T = { cases = {} }

function T.test(name, fn) T.cases[#T.cases + 1] = { name = name, fn = fn } end

local function fmt(v)
    if type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end

function T.eq(actual, expected, msg)
    if actual ~= expected then
        error((msg and (msg .. ": ") or "") .. "expected " .. fmt(expected) .. ", got " .. fmt(actual), 2)
    end
end

function T.ok(v, msg)
    if not v then error(msg or "expected truthy value", 2) end
    return v
end

function T.contains(haystack, needle, msg)
    if type(haystack) ~= "string" or not haystack:find(needle, 1, true) then
        error((msg and (msg .. ": ") or "") .. fmt(needle) .. " not in " .. fmt(haystack), 2)
    end
end

T.ns, T.Stub, T.root = ns, Stub, root

-- Replaces all packs with small fixtures: a general and a names pack (enUS -> zhCN).
-- general: bucket -> text; names: bucket -> text; glossary: key -> text.
function T.fixture(general, names, glossary, reverse)
    ns.Packs.Reset()
    ns.Packs.Register({ id = "T_general", kind = "general", source = "enUS", target = "zhCN", priority = 20,
        levels = 10 })
    ns.Packs.Register({ id = "T_names", kind = "names", source = "enUS", target = "zhCN", priority = 10 })
    local G, N = ns.Pack("T_general"), ns.Pack("T_names")
    for b, text in pairs(general or {}) do G(b, text) end
    for b, text in pairs(names or {}) do N(b, text) end
    ns.AddGlossary("T_names", glossary or {
        murloc = "鱼人", ["molten core"] = "熔火之心", ["un'goro crater"] = "安戈洛环形山",
    })
    if reverse then
        ns.Packs.Register({ id = "T_reverse", kind = "reverse", source = "enUS", target = "zhCN", priority = 30 })
        local R = ns.Pack("T_reverse")
        for b, text in pairs(reverse) do R(b, text) end
    end
    ns.Packs.Activate("enUS", "zhCN")
end

-- Real packs from the repository (slow: loads every dictionary file).
function T.realPacks()
    ns.Packs.Reset()
    ns.Packs.Discover()
    return ns.Packs.Activate("enUS", "zhCN")
end

local files = { "text", "lemma", "dict", "hit", "sources", "core", "tooltip", "cards", "quiz", "data" }
for _, f in ipairs(files) do
    local chunk = assert(loadfile(root .. "/tests/" .. f .. ".lua"))
    chunk(T)
end

local filter = arg[1]
local passed, failed = 0, 0
for _, c in ipairs(T.cases) do
    if not filter or c.name:find(filter, 1, true) then
        Stub.Reset()
        local ok, err = xpcall(c.fn, debug.traceback)
        if ok then
            passed = passed + 1
        else
            failed = failed + 1
            print("FAIL " .. c.name .. "\n  " .. tostring(err))
        end
    end
end
print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)

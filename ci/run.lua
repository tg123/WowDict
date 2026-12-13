-- Offline test runner:  luajit ci/run.lua [filter]   (or lua5.1)
-- Loads the WoW stubs, the addon files in TOC order, then tests/*.lua.

local root = (arg[0]:match("^(.-)[/\\]ci[/\\][^/\\]+$") or ".")
package.path = root .. "/?.lua;" .. package.path

dofile(root .. "/ci/wow_stubs.lua")

local function tocFiles(path)
    local files = {}
    for line in io.lines(path) do
        line = line:gsub("\r", "")
        if line ~= "" and not line:find("^#") then files[#files + 1] = line end
    end
    return files
end

local function loadAddon(dir, name, ns)
    for _, file in ipairs(tocFiles(root .. "/" .. dir .. "/" .. name .. ".toc")) do
        local chunk, err = loadfile(root .. "/" .. dir .. "/" .. file)
        if not chunk then error(err) end
        chunk(name, ns)
    end
    return ns
end

local ns = loadAddon("WowDict", "WowDict", {})

-- WowDict_Data is loaded through C_AddOns.LoadAddOn like in game.
Stub.loadAddOn = function(name)
    if name ~= "WowDict_Data" then return false, "MISSING" end
    local ok, err = pcall(loadAddon, "WowDict_Data", "WowDict_Data", {})
    if not ok then return false, err end
    return true
end

Stub.Fire("ADDON_LOADED", "WowDict")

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

local files = { "lemma", "dict", "hit", "sources", "core", "data" }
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

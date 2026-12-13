local ADDON, ns = ...

-- Entry point: saved settings, the hover driver, slash commands and key
-- binding handlers. Exposed as the global WowDict for WowDict_Data and
-- Bindings.xml.
_G.WowDict = ns

local Dict, Sources, UI, Gamepad = ns.Dict, ns.Sources, ns.UI, ns.Gamepad

local L = {
    NOT_FOUND = "未找到释义",
    LOAD_FAILED = "无法加载词典 WowDict_Data（%s）。请在插件列表中启用它。",
    ENABLED = "屏幕取词已开启",
    DISABLED = "屏幕取词已关闭",
    MODIFIER = "取词按键：%s",
    SOURCE = "取词来源 %s：%s",
    DEBUG = "3 秒内把鼠标移到单词上并按住取词键……",
    NO_PIN = "没有可固定的文字（请先显示提示框或选中一个界面元素）",
    HELP = {
        "/wd - 打开设置",
        "/wd on | off - 开启/关闭屏幕取词",
        "/wd mod alt | ctrl | shift | none - 取词按键（none = 悬停即取词）",
        "/wd source tooltip|quest|chat|nameplate|ui|reader on|off",
        "/wd lookup <word> - 查词",
        "/wd pin - 把当前提示框文字固定到阅读窗口",
        "/wd debug - 诊断：3 秒后报告鼠标下的取词结果",
    },
}
ns.L = L

ns.DEFAULTS = {
    enabled = true,
    modifier = "ALT",
    phonetic = true,
    preload = true,
    maxLines = 4,
    sources = { tooltip = true, quest = true, chat = true, nameplate = true, ui = true, reader = true },
}

ns.SOURCE_NAMES = { "tooltip", "quest", "chat", "nameplate", "ui", "reader" }
ns.MODIFIERS = { "ALT", "CTRL", "SHIFT", "NONE" }

local function copyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            copyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end
ns.CopyDefaults = copyDefaults

function ns.Print(msg)
    local frame = DEFAULT_CHAT_FRAME
    if frame then frame:AddMessage("|cff33ff99WowDict|r: " .. tostring(msg)) end
end

function ns.IsModifierDown(mod)
    if mod == "NONE" then return true end
    if mod == "CTRL" then return IsControlKeyDown() end
    if mod == "SHIFT" then return IsShiftKeyDown() end
    return IsAltKeyDown()
end

local loadWarned = false
function ns.EnsureDict()
    local ok, reason = Dict.Load()
    if not ok and not loadWarned then
        loadWarned = true
        ns.Print(L.LOAD_FAILED:format(tostring(reason)))
    end
    return ok
end

-- Lookup for a hit from Sources.FindAt. Returns popup text or nil.
function ns.DescribeHit(hit, db)
    local words = {}
    for i, t in ipairs(hit.tokens) do words[i] = t.text end
    local entry, i, j = Dict.LookupAt(words, hit.index)
    local parts = {}
    -- Item, spell, zone and NPC names: try the whole line first.
    if hit.source == "tooltip" or hit.source == "nameplate" or (entry == nil) then
        local whole = Dict.LookupPhrase(hit.line)
        if whole and (not entry or whole.key ~= entry.key) then
            parts[#parts + 1] = UI.FormatEntry(whole, hit.line, db)
        end
    end
    if entry then
        parts[#parts + 1] = UI.FormatEntry(entry, table.concat(words, " ", i, j), db)
    end
    if #parts == 0 then return nil end
    return table.concat(parts, "\n\n")
end

-- Hover driver ----------------------------------------------------------------

local INTERVAL = 0.05
local REFRESH = 0.5
local driver = CreateFrame("Frame")
local elapsed, sinceRefresh = 0, 0
local lastX, lastY, lastSig, lastText
local hovering = false

local function stopHover()
    if hovering then
        hovering = false
        lastSig, lastText, lastX, lastY = nil, nil, nil, nil
        UI.Hide()
    end
end

local function onUpdate(_, dt)
    elapsed = elapsed + dt
    if elapsed < INTERVAL then return end
    sinceRefresh = sinceRefresh + elapsed
    elapsed = 0
    local db = ns.db
    if not db or not db.enabled or not ns.IsModifierDown(db.modifier) then
        stopHover()
        return
    end
    local cx, cy = GetCursorPosition()
    if cx == lastX and cy == lastY and sinceRefresh < REFRESH then return end
    lastX, lastY, sinceRefresh = cx, cy, 0

    local ok, hit = pcall(Sources.FindAt, cx, cy, db.sources)
    if not ok or not hit then
        stopHover()
        return
    end
    local sig = tostring(hit.fontString) .. "\0" .. hit.line .. "\0" .. hit.index
    local text = lastText
    if sig ~= lastSig then
        if not ns.EnsureDict() and not ns.Glossary then return end
        local okText, described = pcall(ns.DescribeHit, hit, db)
        if not okText or not described then
            stopHover()
            return
        end
        text, lastText, lastSig = described, described, sig
    end
    hovering = true
    -- Re-anchor every time: the window, tooltip or nameplate may have moved.
    UI.ShowHighlight(hit.rect)
    UI.ShowPopup(text, { rect = hit.rect })
end
driver:SetScript("OnUpdate", onUpdate)

-- Commands & bindings -----------------------------------------------------------

function ns.SetEnabled(on)
    ns.db.enabled = on and true or false
    if not on then stopHover() end
    ns.Print(on and L.ENABLED or L.DISABLED)
end

function ns.Toggle()
    ns.SetEnabled(not ns.db.enabled)
end

local function openReader()
    local text, title = Gamepad.GetPinText()
    if not text then
        ns.Print(L.NO_PIN)
        return false
    end
    ns.EnsureDict()
    return UI.ShowReader(text, title)
end

function ns.Pin()
    if UI.IsReaderShown() then
        UI.HideReader()
        return
    end
    -- Without a cursor, start on the first word right away.
    if openReader() and Gamepad.IsGamepadUI() then UI.StepReader(1, ns.db) end
end

local function step(delta)
    if not UI.IsReaderShown() and not openReader() then return end
    ns.EnsureDict()
    UI.StepReader(delta, ns.db)
end

function ns.NextWord() step(1) end

function ns.PrevWord() step(-1) end

function ns.LookupText(text)
    ns.EnsureDict()
    local words = {}
    for _, t in ipairs(ns.Hit.Tokenize(text or "")) do words[#words + 1] = t.text end
    if #words == 0 then return nil end
    local entry = Dict.LookupPhrase(text) or (#words == 1 and Dict.LookupWord(words[1]))
    if not entry then
        local e, i, j = Dict.LookupAt(words, 1)
        if e then return UI.FormatEntry(e, table.concat(words, " ", i, j), ns.db) end
        return nil
    end
    return UI.FormatEntry(entry, text, ns.db)
end

-- Prints what the hover driver sees, for diagnosing clients/UI modes.
-- Reports 3 seconds after /wd debug so the mouse can be moved onto a word
-- and the lookup key held first.
local function debugReport()
    local db = ns.db or {}
    local cx, cy = GetCursorPosition()
    local foci = Sources.MouseFoci()
    local names = {}
    for i, f in ipairs(foci) do
        names[i] = (f.GetName and f:GetName()) or tostring(f)
    end
    ns.Print(("enabled=%s modifier=%s altDown=%s gamepadUI=%s dictLoaded=%s"):format(
        tostring(db.enabled), tostring(db.modifier), tostring(IsAltKeyDown()),
        tostring(Gamepad.IsGamepadUI()), tostring(Dict.IsLoaded())))
    ns.Print(("cursor=%.0f,%.0f foci=%d [%s] GetMouseFoci=%s"):format(
        cx or -1, cy or -1, #foci, table.concat(names, ", "), tostring(GetMouseFoci ~= nil)))
    local ok, hit = pcall(Sources.FindAt, cx, cy, db.sources)
    if not ok then
        ns.Print("FindAt error: " .. tostring(hit))
    elseif hit then
        ns.Print(("hit source=%s word=%s line=%s"):format(hit.source, hit.tokens[hit.index].text, hit.line))
    else
        ns.Print("hit=nil")
    end
end

function ns.Debug()
    ns.Print(L.DEBUG)
    C_Timer.After(3, debugReport)
end

local function slash(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    local db = ns.db
    if cmd == "" or cmd == "config" or cmd == "options" then
        ns.Options.Open()
    elseif cmd == "on" then
        ns.SetEnabled(true)
    elseif cmd == "off" then
        ns.SetEnabled(false)
    elseif cmd == "toggle" then
        ns.Toggle()
    elseif cmd == "mod" or cmd == "modifier" then
        local m = rest:upper()
        if m == "CONTROL" then m = "CTRL" end
        if tContains(ns.MODIFIERS, m) then db.modifier = m end
        ns.Print(L.MODIFIER:format(db.modifier))
    elseif cmd == "source" then
        local name, state = rest:lower():match("^(%S+)%s*(%S*)$")
        if name and db.sources[name] ~= nil then
            if state == "on" then
                db.sources[name] = true
            elseif state == "off" then
                db.sources[name] = false
            else
                db.sources[name] = not db.sources[name]
            end
            ns.Print(L.SOURCE:format(name, db.sources[name] and "on" or "off"))
        else
            ns.Print(table.concat(ns.SOURCE_NAMES, ", "))
        end
    elseif cmd == "lookup" or cmd == "l" then
        ns.Print(ns.LookupText(rest) or (rest .. ": " .. L.NOT_FOUND))
    elseif cmd == "pin" then
        ns.Pin()
    elseif cmd == "debug" then
        ns.Debug()
    else
        for _, line in ipairs(L.HELP) do ns.Print(line) end
    end
end

SLASH_WOWDICT1 = "/wowdict"
SLASH_WOWDICT2 = "/wd"
SlashCmdList.WOWDICT = slash
ns.Slash = slash

BINDING_HEADER_WOWDICT = "WowDict"
BINDING_NAME_WOWDICT_TOGGLE = "开启/关闭屏幕取词"
BINDING_NAME_WOWDICT_PIN = "固定提示框/选中元素文字到阅读窗口"
BINDING_NAME_WOWDICT_NEXT = "阅读窗口：下一个单词"
BINDING_NAME_WOWDICT_PREV = "阅读窗口：上一个单词"

-- Startup -------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        WowDictDB = copyDefaults(type(WowDictDB) == "table" and WowDictDB or {}, ns.DEFAULTS)
        ns.db = WowDictDB
        local ok, err = pcall(ns.Options.Register)
        if not ok then ns.Print("options: " .. tostring(err)) end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_REGEN_ENABLED" then
        if not (ns.db and ns.db.preload) or Dict.IsLoaded() then return end
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        -- Load the dictionary shortly after login so the first lookup is instant.
        C_Timer.After(3, function()
            if not Dict.IsLoaded() then ns.EnsureDict() end
        end)
    end
end)

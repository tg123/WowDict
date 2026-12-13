local _, ns = ...

-- Settings panel, shown in the display language with the display font.
-- Registered with the Settings UI (or legacy Interface Options). On the
-- Forever gamepad UI a standalone window is used instead, because opening
-- Blizzard's Settings from addon code runs its secure-only gamepad navigation
-- in a tainted context.
local Options = {}
ns.Options = Options

local function label(parent, text, size)
    local fs = parent:CreateFontString(nil, "ARTWORK")
    fs:SetFontObject(ns.UI.GetFont())
    if size == "title" then fs:SetTextColor(1, 0.82, 0) end
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

local function checkbox(parent, text, get, set)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    local fs = cb.Text or cb.text
    if fs then fs:SetText("") end
    local l = label(parent, text)
    l:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    cb.label = l
    cb:SetScript("OnShow", function(self) self:SetChecked(get()) end)
    cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    cb:SetChecked(get())
    return cb
end

-- Radio group of checkboxes. options: { {value=, text=}, ... }
local function radios(parent, place, options, get, set)
    local group = {}
    for _, o in ipairs(options) do
        local cb = checkbox(parent, o.text, function() return get() == o.value end, function()
            set(o.value)
            for _, r in ipairs(group) do r:SetChecked(get() == r.value) end
        end)
        cb.value = o.value
        group[#group + 1] = cb
        place(cb, 32)
    end
    return group
end

local function build(panel)
    local T = ns.T
    local db = function() return ns.db end
    local y = -16
    local function place(w, x)
        w:SetPoint("TOPLEFT", x or 16, y)
        y = y - 26
    end
    local function heading(text)
        local h = label(panel, text, "title")
        h:SetPoint("TOPLEFT", 16, y - 6)
        y = y - 30
    end

    local title = label(panel, "WowDict", "title")
    place(title)
    local sub = label(panel, T.OPT_SUBTITLE)
    sub:SetWidth(560)
    place(sub)

    place(checkbox(panel, T.OPT_ENABLED, function() return db().enabled end, function(v) ns.SetEnabled(v) end))
    place(checkbox(panel, T.OPT_TOOLTIP, function() return db().tooltipPanel end,
        function(v) db().tooltipPanel = v end))
    place(checkbox(panel, T.OPT_PHONETIC, function() return db().phonetic end, function(v) db().phonetic = v end))
    place(checkbox(panel, T.OPT_PRELOAD, function() return db().preload end, function(v) db().preload = v end))

    heading(T.OPT_PACKS)
    for _, p in ipairs(ns.Packs.ForSource(ns.SourceLanguage())) do
        local text = (T.PACK_KINDS[p.kind] or p.id) .. "  (" .. ns.Locale.LanguageName(p.source) .. " → "
            .. ns.Locale.LanguageName(p.target) .. ")"
        place(checkbox(panel, text, function() return not db().disabledPacks[p.id] end,
            function(v) ns.SetPackEnabled(p.id, v) end), 32)
    end

    -- Difficulty: - / + buttons work on every client (slider templates differ).
    local levelLabel = label(panel, "")
    local function refreshLevel() levelLabel:SetText(T.OPT_LEVEL:format(db().minLevel)) end
    for idx, delta in ipairs({ -1, 1 }) do
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetSize(24, 20)
        b:SetText(delta < 0 and "-" or "+")
        b:SetPoint("TOPLEFT", 32 + (idx - 1) * 28, y)
        b:SetScript("OnClick", function()
            ns.SetMinLevel(db().minLevel + delta)
            refreshLevel()
        end)
    end
    levelLabel:SetPoint("TOPLEFT", 92, y - 3)
    panel:HookScript("OnShow", refreshLevel)
    refreshLevel()
    y = y - 24
    local note = label(panel, T.OPT_LEVEL_NOTE)
    note:SetTextColor(0.7, 0.7, 0.7)
    note:SetWidth(520)
    place(note, 32)

    heading(T.OPT_MODIFIER)
    local mods = {}
    for _, m in ipairs(ns.MODIFIERS) do
        mods[#mods + 1] = { value = m, text = m == "NONE" and T.MOD_NONE or (m:sub(1, 1) .. m:sub(2):lower()) }
    end
    radios(panel, place, mods, function() return db().modifier end, function(v) db().modifier = v end)

    heading(T.OPT_LANGUAGE)
    local langs = {}
    for _, t in ipairs(ns.Packs.Targets(ns.SourceLanguage())) do
        langs[#langs + 1] = { value = t, text = ns.Locale.LanguageName(t) }
    end
    radios(panel, place, langs, function() return ns.TargetLanguage() end, function(v) db().target = v end)

    heading(T.OPT_SOURCES)
    for _, s in ipairs(ns.SOURCE_NAMES) do
        place(checkbox(panel, T.SOURCE_NAMES[s], function() return db().sources[s] end,
            function(v) db().sources[s] = v end), 32)
    end

    local pad = label(panel, T.OPT_GAMEPAD)
    pad:SetWidth(560)
    pad:SetPoint("TOPLEFT", 16, y - 8)
    panel.contentHeight = -y + 40
end

local category, legacyPanel, window

function Options.Register()
    local panel = CreateFrame("Frame")
    panel.name = "WowDict"
    build(panel)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, "WowDict")
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
        legacyPanel = panel
    end
end

local function showWindow()
    if not window then
        window = CreateFrame("Frame", "WowDictOptionsWindow", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        window:SetPoint("CENTER")
        window:SetFrameStrata("DIALOG")
        window:SetMovable(true)
        window:EnableMouse(true)
        window:RegisterForDrag("LeftButton")
        window:SetScript("OnDragStart", window.StartMoving)
        window:SetScript("OnDragStop", window.StopMovingOrSizing)
        if window.SetBackdrop then
            window:SetBackdrop({
                bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 32,
                insets = { left = 11, right = 12, top = 12, bottom = 11 },
            })
        end
        local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        build(window)
        window:SetSize(600, window.contentHeight or 640)
        if UISpecialFrames then tinsert(UISpecialFrames, "WowDictOptionsWindow") end
    end
    window:Show()
end

function Options.Open()
    if ns.Gamepad.IsGamepadUI() or InCombatLockdown() then
        showWindow()
    elseif category and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    elseif legacyPanel and InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(legacyPanel)
        InterfaceOptionsFrame_OpenToCategory(legacyPanel)
    else
        showWindow()
    end
end

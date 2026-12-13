local _, ns = ...

-- Settings panel. Registered with the Settings UI (or the legacy Interface
-- Options on older clients). On the Forever gamepad UI a standalone window is
-- used instead, because opening Blizzard's Settings from addon code runs its
-- secure-only gamepad navigation in a tainted context.
local Options = {}
ns.Options = Options

local L = {
    TITLE = "WowDict",
    SUBTITLE = "Hold the lookup key and hover an English word to see its Chinese definition.",
    ENABLED = "Enable word lookup",
    PHONETIC = "Show phonetic transcription",
    PRELOAD = "Load the dictionary after login (no delay on the first lookup)",
    MODIFIER = "Lookup key",
    SOURCES = "Text sources",
    MOD_NAMES = { ALT = "Alt", CTRL = "Ctrl", SHIFT = "Shift", NONE = "None (hover only)" },
    SOURCE_NAMES = {
        tooltip = "Tooltips (items, spells, units)", quest = "Quest and gossip text", chat = "Chat",
        nameplate = "Nameplates", ui = "Other UI text", reader = "Reader window",
    },
    GAMEPAD = "Gamepad: bind \"Pin\" and \"Reader: next/previous word\" under Key Bindings > AddOns > WowDict.",
}

local function checkbox(parent, label, get, set)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    local text = cb.Text or cb.text
    if not text then
        text = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    end
    text:SetText(label)
    cb:SetScript("OnShow", function(self) self:SetChecked(get()) end)
    cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    cb:SetChecked(get())
    return cb
end

local function build(panel)
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.TITLE)
    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    sub:SetText(L.SUBTITLE)

    local y = -64
    local function place(w, x)
        w:SetPoint("TOPLEFT", x or 16, y)
        y = y - 28
    end
    local db = function() return ns.db end

    place(checkbox(panel, L.ENABLED, function() return db().enabled end, function(v) ns.SetEnabled(v) end))
    place(checkbox(panel, L.PHONETIC, function() return db().phonetic end, function(v) db().phonetic = v end))
    place(checkbox(panel, L.PRELOAD, function() return db().preload end, function(v) db().preload = v end))

    local modLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    modLabel:SetPoint("TOPLEFT", 16, y - 6)
    modLabel:SetText(L.MODIFIER)
    y = y - 28
    local radios = {}
    for _, m in ipairs(ns.MODIFIERS) do
        local cb = checkbox(panel, L.MOD_NAMES[m], function() return db().modifier == m end, function()
            db().modifier = m
            for _, r in ipairs(radios) do r:SetChecked(db().modifier == r.value) end
        end)
        cb.value = m
        radios[#radios + 1] = cb
        place(cb, 32)
    end

    local srcLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    srcLabel:SetPoint("TOPLEFT", 16, y - 6)
    srcLabel:SetText(L.SOURCES)
    y = y - 28
    for _, s in ipairs(ns.SOURCE_NAMES) do
        place(checkbox(panel, L.SOURCE_NAMES[s], function() return db().sources[s] end,
            function(v) db().sources[s] = v end), 32)
    end

    local pad = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    pad:SetPoint("TOPLEFT", 16, y - 8)
    pad:SetWidth(560)
    pad:SetJustifyH("LEFT")
    pad:SetText(L.GAMEPAD)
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
        window:SetSize(600, 560)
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

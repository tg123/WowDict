local _, ns = ...

-- Settings panel, shown in the display language with the display font.
-- Registered with the Settings UI (or legacy Interface Options); on the
-- gamepad UI and in combat it shows in WowDict's own window (Options.Open).
local Options = {}
ns.Options = Options

local function label(parent, text, size)
    local fs = parent:CreateFontString(nil, "ARTWORK")
    ns.UI.ApplyFont(fs)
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

-- Minimal dropdown built from plain frames: the client dropdown APIs differ
-- between Retail and Classic, and Blizzard menus misbehave on the gamepad UI.
-- options: { {value=, text=}, ... }
local function dropdown(parent, width, options, get, set)
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local b = CreateFrame("Button", nil, parent, template)
    b:SetSize(width, 24)
    ns.UI.Backdrop(b, 0.9)
    b.text = label(b, "")
    b.text:SetPoint("LEFT", 8, 0)
    b.text:SetPoint("RIGHT", -24, 0)
    local arrow = b:CreateTexture(nil, "ARTWORK")
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(20, 20)
    arrow:SetPoint("RIGHT", -2, 0)

    -- The list lives on UIParent: the settings sit in a scroll area that
    -- would clip it. It opens upward when there is no room below.
    local list = CreateFrame("Frame", nil, UIParent, template)
    list:SetFrameStrata("FULLSCREEN_DIALOG")
    list:SetSize(width, #options * 20 + 12)
    list:SetClampedToScreen(true)
    ns.UI.Backdrop(list, 0.97)
    list:Hide()
    -- Clipping does not hide the button: buildScrolling closes these on scroll.
    parent.dropdownLists = parent.dropdownLists or {}
    table.insert(parent.dropdownLists, list)
    local function openList()
        list:SetScale(b:GetEffectiveScale() / UIParent:GetEffectiveScale())
        list:ClearAllPoints()
        if (b:GetBottom() or 0) - 2 < list:GetHeight() then
            list:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 2)
        else
            list:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2)
        end
        list:Show()
    end

    local function textOf(v)
        for _, o in ipairs(options) do
            if o.value == v then return o.text end
        end
        return tostring(v)
    end
    local function refresh() b.text:SetText(textOf(get())) end

    for i, o in ipairs(options) do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(width - 12, 20)
        row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 20)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 0.82, 0, 0.25)
        local t = label(row, o.text)
        t:SetPoint("LEFT", 4, 0)
        row:SetScript("OnClick", function()
            set(o.value)
            list:Hide()
            refresh()
        end)
    end

    b:SetScript("OnClick", function()
        if list:IsShown() then list:Hide() else openList() end
    end)
    b:SetScript("OnHide", function() list:Hide() end)
    parent:HookScript("OnShow", refresh)
    refresh()
    return b
end

-- Horizontal slider built from plain textures: slider templates differ
-- between clients. text(v) is shown to its right.
local function slider(parent, min, max, get, set, text)
    local s = CreateFrame("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(200, 17)
    s:SetMinMaxValues(min, max)
    s:SetValueStep(1)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local thumb = s:GetThumbTexture()
    if thumb then thumb:SetSize(32, 32) end
    if s.SetBackdrop then
        s:SetBackdrop({
            bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
            tile = true, tileSize = 8, edgeSize = 8,
            insets = { left = 3, right = 3, top = 6, bottom = 6 },
        })
    end
    s:EnableMouse(true)
    local value = label(parent, "")
    value:SetPoint("LEFT", s, "RIGHT", 12, 0)
    local function refresh()
        s:SetValue(get())
        value:SetText(text(get()))
    end
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if v ~= get() then set(v) end
        value:SetText(text(v))
    end)
    parent:HookScript("OnShow", refresh)
    refresh()
    s.label, s.Refresh = value, refresh
    return s
end

-- Slider over a list of values: the entry for the current value, or the first one not below it.
local function choiceSlider(parent, values, get, set, text)
    return slider(parent, 1, #values, function()
        for i, v in ipairs(values) do
            if v == get() then return i end
        end
        for i, v in ipairs(values) do
            if v > get() then return i end
        end
        return #values
    end, function(i) set(values[i]) end, function(i) return text(values[i]) end)
end

local function duration(seconds)
    if seconds >= 60 and seconds % 60 == 0 then return ns.T.MINUTES:format(seconds / 60) end
    return ns.T.SECONDS:format(seconds)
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
    local feedback = label(panel, T.FEEDBACK .. "  farmer1992@gmail.com")
    place(feedback)
    local sub = label(panel, T.OPT_SUBTITLE)
    sub:SetWidth(560)
    place(sub)

    place(checkbox(panel, T.OPT_ENABLED, function() return db().enabled end, function(v) ns.SetEnabled(v) end))
    place(checkbox(panel, T.OPT_TOOLTIP, function() return db().tooltipPanel end,
        function(v) db().tooltipPanel = v end))
    place(checkbox(panel, T.OPT_PHONETIC, function() return db().phonetic end, function(v) db().phonetic = v end))
    place(checkbox(panel, T.OPT_PRELOAD, function() return db().preload end, function(v) db().preload = v end))
    place(checkbox(panel, T.OPT_MINIMAP, function() return not db().minimap.hide end,
        function(v) ns.MinimapButton.SetShown(v) end))

    heading(T.OPT_PACKS)
    local source, target = ns.SourceLanguage(), ns.TargetLanguage()
    -- One row per dictionary that can be loaded: "英 → 汉（ECDICT）". The two
    -- WoW name packs (source index + target names) form one row, shown only
    -- with the target's names pack (Japanese has none but still uses the
    -- index to recognize WoW terms); reverse packs show their real direction.
    -- The glossary comes with WowDict and is not listed.
    local rows, wowRow = {}, nil
    for _, p in ipairs(target and ns.Packs.ForPair(source, target) or {}) do
        if p.kind == "wow-index" or p.kind == "wow-names" then
            if not wowRow then
                wowRow = { ids = {}, from = source, to = target, credit = T.WOW_DATA }
                rows[#rows + 1] = wowRow
            end
            wowRow.ids[#wowRow.ids + 1] = p.id
            wowRow.hasNames = wowRow.hasNames or p.kind == "wow-names"
        elseif p.kind ~= "glossary" then
            local reverse = p.kind == "reverse"
            rows[#rows + 1] = {
                ids = { p.id }, pack = p, from = reverse and target or source, to = reverse and source or target,
                credit = p.credit or p.id,
            }
        end
    end
    for _, row in ipairs(rows) do
        if row ~= wowRow or row.hasNames or target == "jaJP" then
            local text = T.PACK_ROW:format(ns.Locale.ShortName(row.from), ns.Locale.ShortName(row.to), row.credit)
            place(checkbox(panel, text, function() return not db().disabledPacks[row.ids[1]] end,
                function(v)
                    for _, id in ipairs(row.ids) do ns.SetPackEnabled(id, v) end
                end), 32)
            local p = row.pack
            if p and p.levels then
                local s = slider(panel, 1, p.levels, function() return ns.PackLevel(p.id) end,
                    function(v) ns.SetPackLevel(p.id, v) end, function(v) return T.OPT_LEVEL:format(v) end)
                s:SetPoint("TOPLEFT", 62, y - 4)
                y = y - 30
            end
        end
    end
    local more = label(panel, T.OPT_MORE_PACKS)
    more:SetWidth(560)
    more:SetTextColor(0.7, 0.7, 0.7)
    y = y - 8
    place(more)
    y = y - 14

    heading(T.OPT_MODIFIER)
    local mods = {}
    for _, m in ipairs(ns.MODIFIERS) do
        mods[#mods + 1] = { value = m, text = m == "NONE" and T.MOD_NONE or (m:sub(1, 1) .. m:sub(2):lower()) }
    end
    place(dropdown(panel, 220, mods, function() return db().modifier end, function(v) db().modifier = v end), 32)
    y = y - 6

    heading(T.CARDS)
    local cards = function() return ns.db.cards end
    place(checkbox(panel, T.CARDS_ENABLED, function() return cards().enabled end,
        function(v) ns.Cards.SetEnabled(v) end), 32)
    -- The times limit each other (Cards.Timing): the labels show what applies.
    local times = {}
    local function cardTime(values, field, text)
        local s
        s = choiceSlider(panel, values, function() return cards()[field] end, function(v)
            cards()[field] = v
            for _, other in ipairs(times) do
                if other ~= s then other.Refresh() end
            end
        end, text)
        s:SetPoint("TOPLEFT", 36, y - 4)
        y = y - 28
        times[#times + 1] = s
    end
    cardTime(ns.Cards.INTERVALS, "interval", function(v) return T.CARDS_INTERVAL:format(duration(v)) end)
    cardTime(ns.Cards.SHOW, "show", function(v)
        return (v == 0 or v >= cards().interval) and T.CARDS_SHOW_ALWAYS or T.CARDS_SHOW:format(duration(v))
    end)
    cardTime(ns.Cards.REVEAL, "reveal", function(v)
        local _, delay = ns.Cards.Timing()
        return v == 0 and T.CARDS_REVEAL_NOW or T.CARDS_REVEAL:format(duration(delay))
    end)
    place(checkbox(panel, T.CARDS_CONTEXT, function() return cards().context end,
        function(v) cards().context = v end), 32)
    place(checkbox(panel, T.CARDS_COMBAT, function() return cards().hideInCombat end,
        function(v) cards().hideInCombat = v end), 32)
    y = y - 6

    heading(T.OPT_LANGUAGE)
    local langs = {}
    for _, t in ipairs(ns.Packs.Targets(ns.SourceLanguage())) do
        langs[#langs + 1] = { value = t, text = ns.Locale.NativeName(t) }
    end
    -- Language changes apply after a UI reload: offer it right here, next to
    -- whichever language dropdown was changed.
    local function reloadButton()
        local reload = CreateFrame("Button", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
        reload:SetSize(160, 24)
        ns.UI.Backdrop(reload, 0.9)
        local rl = label(reload, T.RELOAD_NOW)
        rl:SetTextColor(1, 0.82, 0)
        rl:SetPoint("CENTER")
        local hl = reload:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.12)
        reload:SetScript("OnClick", function() ReloadUI() end)
        reload:Hide()
        reload:SetPoint("TOPLEFT", 262, y + 26)
        return reload
    end

    if #langs == 0 then
        local none = label(panel, T.NO_TARGET)
        none:SetWidth(560)
        place(none)
        y = y - 14
    else
        local reload
        place(dropdown(panel, 220, langs, function() return ns.TargetLanguage() end,
            function(v) db().target = v; reload:Show() end), 32)
        reload = reloadButton()
    end
    y = y - 6

    heading(T.OPT_UI_LANGUAGE)
    local uiLangs = { { value = "AUTO", text = T.UI_SAME } }
    for _, l in ipairs(ns.Locale.ALL) do
        if ns.Locale.STRINGS[l] and l ~= "esMX" then
            uiLangs[#uiLangs + 1] = { value = l, text = ns.Locale.NativeName(l) }
        end
    end
    local uiReload
    place(dropdown(panel, 220, uiLangs, function() return db().uiLanguage or "AUTO" end,
        function(v) db().uiLanguage = v; uiReload:Show() end), 32)
    uiReload = reloadButton()
    y = y - 6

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

-- Tallest WowDict's own settings window gets; the rest scrolls.
local WINDOW_HEIGHT = 520

local category, settingsPanel, legacyPanel, window

-- Builds the settings into a scrolling child of frame (they are taller than
-- small screens and the Settings canvas). inset: { left, top, right, bottom }.
local function buildScrolling(frame, inset)
    local content = CreateFrame("Frame", nil, frame)
    content:SetSize(600, 100)
    build(content)
    content:SetHeight(content.contentHeight)
    local scroll = ns.UI.ScrollArea(frame, content)
    scroll:SetPoint("TOPLEFT", inset[1], -inset[2])
    scroll:SetPoint("BOTTOMRIGHT", -inset[3], inset[4])
    scroll:HookScript("OnVerticalScroll", function()
        for _, list in ipairs(content.dropdownLists or {}) do list:Hide() end
    end)
    -- Created while frame is visible, so the scroll area gets no OnShow of its own.
    C_Timer.After(0, scroll.Sync)
    frame.content, frame.scroll = content, scroll
    return content
end

-- The page is built when it is first shown, like WowDict's own window: texts
-- created while the game loads, before the bundled font is ready, can stay
-- blank in this hidden panel.
function Options.Register()
    local panel = CreateFrame("Frame")
    panel.name = "WowDict"
    panel:Hide()
    panel:SetScript("OnShow", function(self)
        if self.content then return end
        buildScrolling(self, { 0, 0, 18, 0 })
    end)
    settingsPanel = panel
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, "WowDict")
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
        legacyPanel = panel
    end
    ns.UI.PreloadFont()
end

function Options.Panel() return settingsPanel end

local function showWindow()
    if not window then
        window = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
        -- The scroll bar starts below the close button.
        local content = buildScrolling(window, { 12, 34, 30, 12 })
        local screen = UIParent:GetHeight() or 0
        local h = math.min(content.contentHeight + 46, WINDOW_HEIGHT)
        if screen > 0 then h = math.min(h, screen - 80) end
        window:SetSize(650, h)
        window:SetClampedToScreen(true)
        ns.UI.CloseOnEscape(window)
    end
    window:Show()
end

function Options.Window() return window end

-- Opens WowDict's settings. On the gamepad UI and in combat they show in
-- WowDict's own window (as in MySlot): selecting a Settings category from
-- addon code there runs secure-only SmartNavigation code ("Interface action
-- failed"), and the Settings panel cannot open in combat. Elsewhere the
-- panel opens on WowDict's page; it is selected directly rather than with
-- OpenToCategory, which calls the secure-only SmartNavigation:EnterFocusGroup
-- where the panel supports gamepad focus groups.
function Options.Open()
    if ns.Gamepad.IsGamepadUI() or InCombatLockdown() then
        showWindow()
        return
    end
    local panel = _G.SettingsPanel
    if category and panel and panel.Open and panel.SelectCategory and panel.GetCategoryList then
        panel:Open()
        local entry = panel:GetCategoryList():GetCategory(category.ID or category:GetID())
        if entry then
            if entry.SetExpanded then entry:SetExpanded(true) end
            panel:SelectCategory(entry)
        end
    elseif category and Settings.OpenToCategory then
        Settings.OpenToCategory(category.ID or category:GetID())
    elseif legacyPanel and InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(legacyPanel)
        InterfaceOptionsFrame_OpenToCategory(legacyPanel)
    else
        showWindow()
    end
end
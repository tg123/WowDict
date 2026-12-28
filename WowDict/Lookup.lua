local _, ns = ...

-- Dictionary window with two tabs sharing one list (left) and detail
-- pane (right), both in the display font:
--   search: type English to get matching words as you type, or Chinese
--           (any translation text) to search backwards;
--   book:   the word list (Wordbook.lua), most recent first, with export,
--           import, the flashcards switch (Cards.lua) and the quiz (Quiz.lua).
--           The search box filters it.
-- The star on any row adds the word to the word list or takes it out.
local Dict, UI, Wordbook = ns.Dict, ns.UI, ns.Wordbook
local button = UI.Button
local Lookup = {}
ns.Lookup = Lookup

local WIDTH, HEIGHT = 560, 430
local LIST_WIDTH = 180
local ROWS = 15
local ROW_HEIGHT = 20
local VIEWS = { "search", "book" }
-- Raid target star: present in every client.
local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"

local frame, export, import, create

local function isLatin(text)
    return not text:find("[\128-\255]")
end

local function setStar(tex, on)
    if tex.SetDesaturated then tex:SetDesaturated(not on) end
    tex:SetAlpha(on and 1 or 0.3)
end

-- How often a listed word was looked up by hovering, and the sentence it
-- was found in, below its entry under a label.
local function contextInfo(key)
    local w = key and Wordbook.Get(key)
    if not w then return "" end
    local C, out = UI.COLORS, ""
    if (w.n or 0) > 0 then out = "\n\n" .. C.GREY .. ns.T.LOOKED_UP:format(w.n) .. "|r" end
    if w.ctx then
        out = out .. "\n\n" .. C.GOLD .. ns.T.CONTEXT .. "|r\n" .. C.GREY .. UI.Escape(w.ctx) .. "|r"
    end
    return out
end

local function selectKey(key)
    frame.selected = key
    for _, row in ipairs(frame.rows) do
        row.sel:SetShown(row.key ~= nil and row.key == key)
    end
    local text
    if key then
        -- Words hidden by difficulty still show: the user asked for this one.
        local e = Dict.LookupEntryUnfiltered(key)
        text = (e and UI.FormatEntry(e, key, ns.db) or UI.FormatNotFound(key)) .. contextInfo(key)
    end
    frame.detail:SetText(text or "")
    frame.remove:SetEnabled(key ~= nil)
end

local function search(query)
    query = (query or ""):gsub("^%s+", ""):gsub("%s+$", "")
    frame.results = {}
    -- Another text, or none, ends what Lookup.OpenWord asked for.
    if query ~= frame.word then frame.word = nil end
    if frame.view == "book" then
        ns.EnsureDict()
        frame.results = Wordbook.List(query)
    elseif query ~= "" and ns.EnsureDict() then
        if query == frame.word then
            -- Opened for this word (Lookup.OpenWord): any script, never a reverse search.
            frame.results = Dict.Suggest(query, ROWS * 4)
            for i, k in ipairs(frame.results) do
                if k == query then
                    table.remove(frame.results, i)
                    break
                end
            end
            table.insert(frame.results, 1, query)
        elseif isLatin(query) then
            frame.results = Dict.Suggest(query, ROWS * 4)
            -- Show the word as typed first when it resolves through a lemma or compound.
            local norm = ns.Lemma.For(ns.SourceLanguage()).Normalize(query)
            if norm and frame.results[1] ~= norm then
                local e = Dict.LookupWord(query) or (not query:find(" ") and Dict.LookupCompound(query))
                if e then table.insert(frame.results, 1, norm) end
            end
        else
            frame.results = Dict.ReverseLookup(query, ROWS * 4)
        end
    end
    frame.offset = 0
    Lookup.Refresh()
    selectKey(frame.results[1])
    if #frame.results == 0 and frame.view == "book" then
        frame.detail:SetText(UI.COLORS.GREY .. ns.T.WORDBOOK_EMPTY .. "|r")
    elseif #frame.results == 0 and query ~= "" then
        frame.detail:SetText(UI.COLORS.GREY .. (ns.TargetLanguage() and ns.T.NO_RESULTS or ns.T.NO_TARGET) .. "|r")
    end
end

local function tabLabel(view)
    if view == "search" then return ns.T.TAB_SEARCH end
    local n = Wordbook.Count()
    return ns.T.WORDBOOK .. (n > 0 and (" (" .. n .. ")") or "")
end

function Lookup.Refresh()
    for i, row in ipairs(frame.rows) do
        local key = frame.results[frame.offset + i]
        row.key = key
        row.text:SetText(key or "")
        setStar(row.star.icon, key ~= nil and Wordbook.Has(key))
        row:SetShown(key ~= nil)
        row.sel:SetShown(key ~= nil and key == frame.selected)
    end
    for _, view in ipairs(VIEWS) do
        local tab = frame.tabs[view]
        tab.text:SetText(tabLabel(view))
        tab:SetWidth(tab.text:GetStringWidth() + 20)
        local on = view == frame.view
        if on then tab.text:SetTextColor(1, 0.82, 0) else tab.text:SetTextColor(0.6, 0.6, 0.6) end
        tab.line:SetShown(on)
    end
    frame.hint:SetText(frame.view == "search" and ns.T.LOOKUP_HINT or ns.T.FILTER_HINT)
    frame.remove:SetShown(frame.view == "book")
    frame.export:SetShown(frame.view == "book")
    frame.import:SetShown(frame.view == "book")
    frame.cards:SetShown(frame.view == "book")
    frame.quiz:SetShown(frame.view == "book")
end

-- Switches tab: "search" or "book".
function Lookup.ShowTab(view)
    frame = frame or create()
    frame.view = view
    frame:Show()
    -- Each tab starts with an empty search box.
    frame.settingText = true
    frame.box:SetText("")
    frame.settingText = false
    search("")
    frame.box:SetFocus()
end

function Lookup.Tab()
    return frame and frame.view
end

-- Reloads the word list tab in place (words added while it is open), keeping the selection.
local function reload()
    local function indexOf(list, key)
        for i, k in ipairs(list) do
            if k == key then return i end
        end
    end
    local selected, offset = frame.selected, frame.offset
    local oldIndex = indexOf(frame.results, selected) or (offset + 1)
    search(frame.box:GetText())
    frame.offset = math.min(offset, math.max(0, #frame.results - ROWS))
    local index = indexOf(frame.results, selected)
    if index then
        -- Scroll minimally so the surviving selection stays visible.
        if index <= frame.offset then
            frame.offset = index - 1
        elseif index > frame.offset + ROWS then
            frame.offset = index - ROWS
        end
    else
        -- When the selected word is gone, select the one now at its position, kept within the visible rows.
        index = math.max(frame.offset + 1, math.min(oldIndex, #frame.results, frame.offset + ROWS))
    end
    Lookup.Refresh()
    if frame.results[index] then selectKey(frame.results[index]) end
end

-- Wordbook.lua calls this after the word list changes.
function Lookup.OnWordbookChanged()
    if not (frame and frame:IsShown()) then return end
    if frame.view == "book" then
        reload()
    else
        Lookup.Refresh()
        if frame.selected then selectKey(frame.selected) end
    end
end

function Lookup.ToggleStar(key)
    if key then Wordbook.Toggle(key) end
end

local function removeSelected()
    if frame.selected then Wordbook.Remove(frame.selected) end
end

-- Window with a title, a hint and a large text box, for export and import.
local function textWindow()
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", nil, UIParent, template)
    f:SetSize(520, 340)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(50)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    UI.Backdrop(f, 0.98)

    f.title = f:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(f.title)
    f.title:SetTextColor(1, 0.82, 0)
    f.title:SetPoint("TOPLEFT", 14, -12)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)

    f.hint = f:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(f.hint)
    f.hint:SetTextColor(0.6, 0.6, 0.6)
    f.hint:SetPoint("TOPLEFT", 14, -34)
    f.hint:SetWidth(492)
    f.hint:SetJustifyH("LEFT")
    if f.hint.SetWordWrap then f.hint:SetWordWrap(true) end

    local box = CreateFrame("EditBox", nil, f)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    UI.ApplyFont(box, 12)
    box:SetWidth(470)
    box:SetScript("OnEscapePressed", function() f:Hide() end)
    local scroll = UI.ScrollArea(f, box)
    scroll:SetPoint("TOPLEFT", 14, -72)
    scroll:SetPoint("BOTTOMRIGHT", -32, 14)
    f.box, f.scroll = box, scroll

    UI.CloseOnEscape(f)
    f:Hide()
    return f
end

local function getExport()
    if export then return export end
    export = textWindow()
    -- Read-only: typing restores the export text.
    export.box:SetScript("OnTextChanged", function(self, userInput)
        if userInput and export.text then
            self:SetText(export.text)
            self:HighlightText()
        end
    end)
    return export
end

-- Opens the export window with the word list as CSV, selected for copying.
function Lookup.Export()
    local keys = Wordbook.List()
    local f = getExport()
    if import then import:Hide() end
    f.text = Wordbook.Export(keys)
    f.title:SetText(ns.T.EXPORT_TITLE:format(#keys))
    f.hint:SetText(ns.T.EXPORT_HINT)
    f.box:SetText(f.text)
    f:Show()
    f.box:SetFocus()
    f.box:HighlightText()
    return f
end

function Lookup.ExportFrame() return export end

-- Imports the text in the box. Lines whose word is not in the dictionaries
-- stay there to be corrected.
local function runImport()
    -- The edit box gives every | as ||.
    local added, listed, unknown = Wordbook.Import((import.box:GetText() or ""):gsub("||", "|"))
    if not added then
        import.hint:SetText(ns.T.NO_TARGET)
        return
    end
    if added + listed + #unknown == 0 then return end
    local status = ns.T.IMPORT_DONE:format(added, listed)
    if #unknown > 0 then status = status .. "\n" .. ns.T.IMPORT_LEFT:format(#unknown) end
    import.hint:SetText(status)
    import.box:SetText(UI.Escape(table.concat(unknown, "\n")))
    import.scroll.ScrollTo(0)
end

local function getImport()
    if import then return import end
    import = textWindow()
    import.title:SetText(ns.T.IMPORT_TITLE)
    local box, scroll = import.box, import.scroll
    scroll:SetPoint("BOTTOMRIGHT", -32, 42)
    -- The box is only as tall as its text: click anywhere below it to type.
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseDown", function() box:SetFocus() end)
    -- Keeps the cursor in view.
    box:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local top, view = scroll:GetVerticalScroll() or 0, scroll:GetHeight() or 0
        if -y < top then
            scroll.ScrollTo(-y)
        elseif -y + height > top + view then
            scroll.ScrollTo(-y + height - view)
        end
    end)
    import.run = button(import, ns.T.IMPORT, 140)
    import.run:SetPoint("BOTTOMRIGHT", -12, 12)
    import.run:SetScript("OnClick", runImport)
    return import
end

-- Opens the import window, empty, to paste words into.
function Lookup.Import()
    local f = getImport()
    if export then export:Hide() end
    f.hint:SetText(ns.T.IMPORT_HINT)
    f.box:SetText("")
    f:Show()
    f.box:SetFocus()
    return f
end

function Lookup.ImportFrame() return import end

function create()
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", nil, UIParent, template)
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    UI.Backdrop(f, 0.96)

    -- Tabs in the title row: text with a gold underline on the current one.
    f.tabs = {}
    local prev
    for _, view in ipairs(VIEWS) do
        local tab = CreateFrame("Button", nil, f)
        tab:SetHeight(24)
        if prev then
            tab:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        else
            tab:SetPoint("TOPLEFT", 8, -6)
        end
        tab.text = tab:CreateFontString(nil, "ARTWORK")
        UI.ApplyFont(tab.text)
        tab.text:SetPoint("CENTER")
        local hl = tab:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        tab.line = tab:CreateTexture(nil, "ARTWORK")
        tab.line:SetColorTexture(1, 0.82, 0, 0.9)
        tab.line:SetPoint("BOTTOMLEFT", 6, 1)
        tab.line:SetPoint("BOTTOMRIGHT", -6, 1)
        tab.line:SetHeight(2)
        tab:SetScript("OnClick", function() Lookup.ShowTab(view) end)
        f.tabs[view] = tab
        prev = tab
    end

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)

    -- Title bar buttons that look like the close button with a yellow icon.
    -- Red-button clients (Retail, Forever, recent Classic) have no blank square
    -- red button atlas, so reuse the close button's art at its exact size and
    -- hide the X under the red button's center slice (same height and gold
    -- top/bottom edges). Other clients get a square standard button.
    local closeTex = close.GetNormalTexture and close:GetNormalTexture()
    local closeAtlas = closeTex and closeTex.GetAtlas and closeTex:GetAtlas()
    local redStyle = type(closeAtlas) == "string" and closeAtlas:lower():find("redbutton%-exit") ~= nil
    -- setIcon(texture) sets the icon art. tip stays English: GameTooltip's font has no Chinese glyphs.
    local function titleButton(anchor, setIcon, tip, onClick)
        local b
        if redStyle then
            b = CreateFrame("Button", nil, f)
            b:SetSize(close:GetSize())
            b:SetNormalAtlas(closeAtlas)
            local pushedTex = close:GetPushedTexture()
            b:SetPushedAtlas(pushedTex and pushedTex:GetAtlas() or closeAtlas)
            -- Soft highlight: the close button's own highlight art may include the X.
            local hl = b:CreateTexture(nil, "HIGHLIGHT")
            hl:SetPoint("TOPLEFT", 3, -3)
            hl:SetPoint("BOTTOMRIGHT", -3, 3)
            hl:SetColorTexture(1, 1, 1, 0.15)
            local cover = b:CreateTexture(nil, "OVERLAY", nil, 1)
            cover:SetAtlas("_128-redbutton-center")
            local w = b:GetWidth()
            cover:SetPoint("TOPLEFT", w * 0.2, 0)
            cover:SetPoint("BOTTOMRIGHT", -w * 0.2, 0)
            b:HookScript("OnMouseDown", function() cover:SetAtlas("_128-redbutton-center-pressed") end)
            b:HookScript("OnMouseUp", function() cover:SetAtlas("_128-redbutton-center") end)
        else
            b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
            b:SetSize(22, 22)
            b:SetText("")
        end
        b:SetPoint("RIGHT", anchor, "LEFT", redStyle and 0 or -2, 0)
        local size = b:GetHeight()
        local icon = b:CreateTexture(nil, "OVERLAY", nil, 2)
        setIcon(icon)
        icon:SetSize(size * 0.5, size * 0.5)
        icon:SetPoint("CENTER")
        -- Same gold as the close button's X, whatever the source colours are.
        if icon.SetDesaturated then icon:SetDesaturated(true) end
        icon:SetVertexColor(1, 0.82, 0)
        b:HookScript("OnMouseDown", function() icon:SetPoint("CENTER", 1, -1) end)
        b:HookScript("OnMouseUp", function() icon:SetPoint("CENTER") end)
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(tip)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end

    local GEAR_ATLAS = "questlog-icon-setting"
    f.settingsButton = titleButton(close, function(icon)
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(GEAR_ATLAS) then
            icon:SetAtlas(GEAR_ATLAS)
        else
            icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
    end, "Settings", function()
        f:Hide()
        ns.Options.Open()
    end)

    local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    box:SetSize(WIDTH - 40, 24)
    box:SetPoint("TOPLEFT", 20, -34)
    box:SetAutoFocus(false)
    UI.ApplyFont(box)
    -- Search on every change: text committed by an input method (Chinese)
    -- does not count as user input in some clients.
    box:SetScript("OnTextChanged", function(self)
        if not f.settingText then search(self:GetText()) end
    end)
    box:SetScript("OnEnterPressed", function(self)
        search(self:GetText())
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    f.box = box

    local hint = f:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(hint)
    hint:SetTextColor(0.6, 0.6, 0.6)
    hint:SetPoint("LEFT", box, "LEFT", 4, 0)
    hint:SetText(ns.T.LOOKUP_HINT)
    f.hint = hint
    box:HookScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)

    f.export = button(f, ns.T.EXPORT, 92)
    f.export:SetPoint("BOTTOMLEFT", 12, 10)
    f.export:SetScript("OnClick", function() Lookup.Export() end)
    f.import = button(f, ns.T.IMPORT, 92)
    f.import:SetPoint("LEFT", f.export, "RIGHT", 6, 0)
    f.import:SetScript("OnClick", function() Lookup.Import() end)
    f.remove = button(f, ns.T.REMOVE, 88)
    f.remove:SetPoint("LEFT", f.import, "RIGHT", 6, 0)
    f.remove:SetScript("OnClick", removeSelected)
    f.cards = button(f, ns.T.CARDS, 124)
    f.cards:SetPoint("BOTTOMRIGHT", -12, 10)
    f.cards:SetScript("OnClick", function() ns.Cards.Toggle() end)
    f.quiz = button(f, ns.T.QUIZ, 110)
    f.quiz:SetPoint("RIGHT", f.cards, "LEFT", -6, 0)
    f.quiz:SetScript("OnClick", function() ns.Quiz.Open() end)

    -- Result list.
    local list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", 12, -66)
    list:SetSize(LIST_WIDTH, ROWS * ROW_HEIGHT)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        local max = math.max(0, #f.results - ROWS)
        f.offset = math.max(0, math.min(max, f.offset - delta * 3))
        Lookup.Refresh()
    end)
    f.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(LIST_WIDTH, ROW_HEIGHT)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.12)
        row.sel = row:CreateTexture(nil, "BACKGROUND")
        row.sel:SetAllPoints()
        row.sel:SetColorTexture(1, 0.82, 0, 0.25)
        row.sel:Hide()
        row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.text:SetPoint("LEFT", 6, 0)
        row.text:SetPoint("RIGHT", -24, 0)
        row.text:SetJustifyH("LEFT")
        if row.text.SetWordWrap then row.text:SetWordWrap(false) end
        row:SetScript("OnClick", function(self) selectKey(self.key) end)
        -- Star: adds the word to the word list or takes it out.
        row.star = CreateFrame("Button", nil, row)
        row.star:SetSize(ROW_HEIGHT, ROW_HEIGHT)
        row.star:SetPoint("RIGHT", -2, 0)
        row.star.icon = row.star:CreateTexture(nil, "ARTWORK")
        row.star.icon:SetTexture(STAR)
        row.star.icon:SetSize(14, 14)
        row.star.icon:SetPoint("CENTER")
        row.star:SetScript("OnClick", function() Lookup.ToggleStar(row.key) end)
        row:Hide()
        f.rows[i] = row
    end

    local divider = f:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(1, 1, 1, 0.15)
    divider:SetPoint("TOPLEFT", LIST_WIDTH + 18, -66)
    divider:SetSize(1, ROWS * ROW_HEIGHT)

    local detail = f:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(detail)
    detail:SetPoint("TOPLEFT", LIST_WIDTH + 30, -68)
    detail:SetWidth(WIDTH - LIST_WIDTH - 46)
    detail:SetJustifyH("LEFT")
    detail:SetJustifyV("TOP")
    if detail.SetWordWrap then detail:SetWordWrap(true) end
    f.detail = detail

    f.results, f.offset, f.view = {}, 0, "search"
    f.export:Hide()
    f.import:Hide()
    f.remove:Hide()
    f.cards:Hide()
    f.quiz:Hide()
    UI.CloseOnEscape(f)
    f:Hide()
    return f
end

-- Opens the window; a query switches to the search tab and looks it up.
-- isWord: the query is a word of the game's language, not free text.
function Lookup.Open(query, isWord)
    frame = frame or create()
    frame:Show()
    if query and query ~= "" then
        frame.view = "search"
        frame.word = isWord and query or nil
        frame.settingText = true
        frame.box:SetText(query)
        frame.settingText = false
        search(query)
    else
        if frame.view == "search" then Lookup.Refresh() else reload() end
        frame.box:SetFocus()
    end
end

-- Opens the window on a word of the game's language (a word list key).
function Lookup.OpenWord(key)
    Lookup.Open(key, true)
end

function Lookup.Toggle()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        Lookup.Open()
    end
end

function Lookup.Frame() return frame end

function Lookup.IsShown()
    return frame and frame:IsShown() or false
end

-- For tests: current result keys and detail text.
function Lookup.State()
    return frame and frame.results or {}, frame and frame.detail:GetText() or nil
end

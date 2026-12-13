local _, ns = ...

-- Dictionary window: type English to get matching words as you type, or
-- Chinese (any translation text) to search backwards. The list is on the
-- left, the selected entry on the right, both in the display font.
local Dict, UI = ns.Dict, ns.UI
local Lookup = {}
ns.Lookup = Lookup

local WIDTH, HEIGHT = 560, 400
local LIST_WIDTH = 180
local ROWS = 15
local ROW_HEIGHT = 20

local frame

local function isLatin(text)
    return not text:find("[\128-\255]")
end

local function selectKey(key)
    frame.selected = key
    for _, row in ipairs(frame.rows) do
        row.sel:SetShown(row.key ~= nil and row.key == key)
    end
    local text
    if key then
        local e = Dict.Get(key) or Dict.LookupWord(key)
        text = e and UI.FormatEntry(e, key, ns.db) or UI.FormatNotFound(key)
    end
    frame.detail:SetText(text or "")
end

local function search(query)
    query = (query or ""):gsub("^%s+", ""):gsub("%s+$", "")
    frame.results = {}
    if query ~= "" then
        ns.EnsureDict()
        if isLatin(query) then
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
    if #frame.results == 0 and query ~= "" then
        frame.detail:SetText(UI.COLORS.GREY .. ns.T.NO_RESULTS .. "|r")
    end
end

function Lookup.Refresh()
    for i, row in ipairs(frame.rows) do
        local key = frame.results[frame.offset + i]
        row.key = key
        row.text:SetText(key or "")
        row:SetShown(key ~= nil)
        row.sel:SetShown(key ~= nil and key == frame.selected)
    end
end

local function create()
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", "WowDictLookupFrame", UIParent, template)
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

    local title = f:CreateFontString(nil, "ARTWORK")
    title:SetFontObject(UI.GetFont())
    title:SetTextColor(1, 0.82, 0)
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText(ns.T.LOOKUP_TITLE)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)

    -- Settings button that looks like the close button with a yellow gear.
    -- Red-button clients (Retail, Forever, recent Classic) have no blank square
    -- red button atlas, so reuse the close button's art at its exact size and
    -- hide the X under the red button's center slice (same height and gold
    -- top/bottom edges). Other clients get a square standard button.
    local GEAR_ATLAS = "questlog-icon-setting"
    local closeTex = close.GetNormalTexture and close:GetNormalTexture()
    local closeAtlas = closeTex and closeTex.GetAtlas and closeTex:GetAtlas()
    local redStyle = type(closeAtlas) == "string" and closeAtlas:lower():find("redbutton%-exit") ~= nil
    local settings
    if redStyle then
        settings = CreateFrame("Button", nil, f)
        settings:SetSize(close:GetSize())
        settings:SetNormalAtlas(closeAtlas)
        local pushedTex = close:GetPushedTexture()
        settings:SetPushedAtlas(pushedTex and pushedTex:GetAtlas() or closeAtlas)
        -- Soft highlight: the close button's own highlight art may include the X.
        local hl = settings:CreateTexture(nil, "HIGHLIGHT")
        hl:SetPoint("TOPLEFT", 3, -3)
        hl:SetPoint("BOTTOMRIGHT", -3, 3)
        hl:SetColorTexture(1, 1, 1, 0.15)
        local cover = settings:CreateTexture(nil, "OVERLAY", nil, 1)
        cover:SetAtlas("_128-redbutton-center")
        local w = settings:GetWidth()
        cover:SetPoint("TOPLEFT", w * 0.2, 0)
        cover:SetPoint("BOTTOMRIGHT", -w * 0.2, 0)
        settings:HookScript("OnMouseDown", function() cover:SetAtlas("_128-redbutton-center-pressed") end)
        settings:HookScript("OnMouseUp", function() cover:SetAtlas("_128-redbutton-center") end)
    else
        settings = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        settings:SetSize(22, 22)
        settings:SetText("")
    end
    settings:SetPoint("RIGHT", close, "LEFT", redStyle and 0 or -2, 0)
    local size = settings:GetHeight()
    local gear = settings:CreateTexture(nil, "OVERLAY", nil, 2)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(GEAR_ATLAS) then
        gear:SetAtlas(GEAR_ATLAS)
    else
        gear:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
        gear:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    gear:SetSize(size * 0.5, size * 0.5)
    gear:SetPoint("CENTER")
    -- Same gold as the close button's X, whatever the source colours are.
    if gear.SetDesaturated then gear:SetDesaturated(true) end
    gear:SetVertexColor(1, 0.82, 0)
    settings:HookScript("OnMouseDown", function() gear:SetPoint("CENTER", 1, -1) end)
    settings:HookScript("OnMouseUp", function() gear:SetPoint("CENTER") end)
    settings:SetScript("OnClick", function()
        f:Hide()
        ns.Options.Open()
    end)
    -- GameTooltip text stays English: its font has no Chinese glyphs.
    settings:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Settings")
        GameTooltip:Show()
    end)
    settings:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.settingsButton = settings

    local box = CreateFrame("EditBox", "WowDictLookupBox", f, "InputBoxTemplate")
    box:SetSize(WIDTH - 40, 24)
    box:SetPoint("TOPLEFT", 20, -34)
    box:SetAutoFocus(false)
    box:SetFontObject(UI.GetFont())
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
    hint:SetFontObject(UI.GetFont())
    hint:SetTextColor(0.6, 0.6, 0.6)
    hint:SetPoint("LEFT", box, "LEFT", 4, 0)
    hint:SetText(ns.T.LOOKUP_HINT)
    box:HookScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "") end)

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
        row.text:SetPoint("RIGHT", -4, 0)
        row.text:SetJustifyH("LEFT")
        if row.text.SetWordWrap then row.text:SetWordWrap(false) end
        row:SetScript("OnClick", function(self) selectKey(self.key) end)
        row:Hide()
        f.rows[i] = row
    end

    local divider = f:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(1, 1, 1, 0.15)
    divider:SetPoint("TOPLEFT", LIST_WIDTH + 18, -66)
    divider:SetSize(1, ROWS * ROW_HEIGHT)

    local detail = f:CreateFontString(nil, "ARTWORK")
    detail:SetFontObject(UI.GetFont())
    detail:SetPoint("TOPLEFT", LIST_WIDTH + 30, -68)
    detail:SetWidth(WIDTH - LIST_WIDTH - 46)
    detail:SetJustifyH("LEFT")
    detail:SetJustifyV("TOP")
    if detail.SetWordWrap then detail:SetWordWrap(true) end
    f.detail = detail

    f.results, f.offset = {}, 0
    if UISpecialFrames then tinsert(UISpecialFrames, "WowDictLookupFrame") end
    f:Hide()
    return f
end

function Lookup.Open(query)
    frame = frame or create()
    frame:Show()
    if query and query ~= "" then
        frame.settingText = true
        frame.box:SetText(query)
        frame.settingText = false
        search(query)
    else
        frame.box:SetFocus()
    end
end

function Lookup.Toggle()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        Lookup.Open()
    end
end

function Lookup.IsShown()
    return frame and frame:IsShown() or false
end

-- For tests: current result keys and detail text.
function Lookup.State()
    return frame and frame.results or {}, frame and frame.detail:GetText() or nil
end

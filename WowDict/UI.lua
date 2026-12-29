local _, ns = ...

-- Result popup, word highlight and the reader window (pinned text that can be
-- hovered with the mouse or stepped through word by word with a gamepad).
local Hit, Dict = ns.Hit, ns.Dict
local UI = {}
ns.UI = UI

local BACKDROP = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local POPUP_WIDTH = 320
local GOLD, GREY, GREEN, WHITE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffffffff"

local function backdrop(frame, alpha)
    if frame.SetBackdrop then
        frame:SetBackdrop(BACKDROP)
        frame:SetBackdropColor(0.05, 0.05, 0.08, alpha or 0.92)
        frame:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
end

local function escape(s)
    return (s:gsub("|", "||"))
end
UI.Escape = escape
UI.Backdrop = function(frame, alpha) backdrop(frame, alpha) end
UI.COLORS = { GOLD = GOLD, GREY = GREY, GREEN = GREEN, WHITE = WHITE }

-- The display font follows the target language: English clients have no
-- Chinese glyphs, so zhCN uses a bundled subset of Noto Sans SC
-- (tools/build_font.py). Other languages use the game's tooltip font.
-- Fonts are set directly on each FontString/EditBox (no named font objects).
--
-- The client loads the bundled font (several MB) in the background: text set
-- before it is ready is laid out with the fallback glyphs (no CJK on Western
-- clients) and stays blank until set again. FontStrings set up before a probe
-- renders a CJK glyph with the font are re-applied once it does.
local pendingFont = setmetatable({}, { __mode = "k" })
local fontReady, fontWatch = false, nil
local FONT_PROBE, FONT_WATCH_SECONDS = "中", 30
local fontCallbacks, fontLoaded = {}, false

local function reapplyFont()
    for obj in pairs(pendingFont) do
        local font, size, flags = obj:GetFont()
        if font then obj:SetFont(font, size, flags) end
        local text = obj:GetText()
        if text then
            obj:SetText("")
            obj:SetText(text)
        end
    end
    pendingFont = setmetatable({}, { __mode = "k" })
end

local function watchFont(path)
    if fontWatch or not CreateFrame then return end
    fontWatch = CreateFrame("Frame", nil, UIParent)
    local probe = fontWatch:CreateFontString(nil, "BACKGROUND")
    probe:SetFont(path, 13, "")
    probe:SetAlpha(0)
    local elapsed = 0
    fontWatch:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + (dt or 0)
        probe:SetText("")
        probe:SetText(FONT_PROBE)
        fontLoaded = (probe:GetStringWidth() or 0) > 1
        if fontLoaded or elapsed > FONT_WATCH_SECONDS then
            fontReady = true
            self:SetScript("OnUpdate", nil)
            reapplyFont()
            for _, fn in ipairs(fontCallbacks) do fn(fontLoaded) end
        end
    end)
end

-- Starts loading the bundled font, so that it is ready when a window is first opened.
function UI.PreloadFont()
    local path = ns.Locale.FontPath()
    if path then watchFont(path) end
end

-- Calls fn(loaded) once the bundled font renders, or with false when it does
-- not in time. At once when that is already known.
function UI.OnFontReady(fn)
    if fontReady then
        fn(fontLoaded)
        return
    end
    fontCallbacks[#fontCallbacks + 1] = fn
    UI.PreloadFont()
end

function UI.ApplyFont(obj, size)
    local path = ns.Locale.FontPath()
    if path then
        obj:SetFont(path, size or 13, "")
    end
    -- SetFont's return value differs between clients; check the result instead.
    if not (path and obj:GetFont()) and _G.GameTooltipText then
        obj:SetFontObject(_G.GameTooltipText)
    elseif path and not fontReady and obj:GetObjectType() == "FontString" then
        pendingFont[obj] = true
        watchFont(path)
    end
    if obj.SetShadowOffset then
        obj:SetShadowColor(0, 0, 0, 1)
        obj:SetShadowOffset(1, -1)
    end
end

-- Standard red button.
function UI.Button(parent, text, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    -- Button templates use the game font, which may lack the interface language's glyphs.
    local fs = b.GetFontString and b:GetFontString()
    if fs then UI.ApplyFont(fs, 12) end
    return b
end
-- Esc closes the frame without UISpecialFrames (which needs a global name).
-- Esc is only consumed out of combat: SetPropagateKeyboardInput is
-- restricted in combat, where the frame just hides.
function UI.CloseOnEscape(frame)
    frame:EnableKeyboard(true)
    local function propagate(on)
        if frame.SetPropagateKeyboardInput and not InCombatLockdown() then
            frame:SetPropagateKeyboardInput(on)
        end
    end
    frame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            propagate(false)
            self:Hide()
        else
            propagate(true)
        end
    end)
    frame:HookScript("OnShow", function() propagate(true) end)
    propagate(true)
end

local ORANGE = "|cffff9f40"

-- Short translation of an entry, for compound parts and the tooltip panel.
function UI.ShortText(entry)
    return entry.official or entry.wowWord or entry.wow or entry.defs[1]
        or (entry.untranslatedWow and ns.T.WOW_UNTRANSLATED) or ""
end

-- Text block for an entry, used by the popup, the reader and the dictionary window.
function UI.FormatEntry(entry, headword, db)
    db = db or {}
    local T = ns.T
    local lines = {}
    local head = GOLD .. escape(headword or entry.key) .. "|r"
    if entry.compound then
        lines[1] = head .. GREY .. "  = " .. escape(entry.key) .. "|r"
        for _, part in ipairs(entry.parts) do
            lines[#lines + 1] = WHITE .. escape(part[1]) .. ": " .. escape(UI.ShortText(part[2])) .. "|r"
        end
        return table.concat(lines, "\n")
    end
    if entry.lemma or entry.form then
        head = head .. GREY .. "  → " .. escape(entry.lemma or entry.key) .. "|r"
    end
    -- Tell WoW coinages from real words: the main question while reading quests.
    if entry.coined then
        head = head .. "  " .. ORANGE .. "[" .. T.COINED .. "]|r"
    elseif #entry.defs > 0 and (entry.official or entry.wowWord or entry.wow) then
        head = head .. "  " .. GREY .. "[" .. ns.Locale.LanguageName(ns.SourceLanguage()) .. "]|r"
    end
    if db.phonetic ~= false and entry.phonetic then
        head = head .. "  " .. GREY .. "[" .. escape(entry.phonetic) .. "]|r"
    end
    if entry.level and not entry.coined then
        head = head .. "  " .. GREY .. T.LEVEL:format(entry.level) .. "|r"
    end
    lines[1] = head
    if entry.official then
        local kind = T.KINDS[entry.officialKind] or T.KINDS.w
        lines[#lines + 1] = GREEN .. "[" .. kind .. "] " .. escape(entry.official) .. "|r"
    end
    if entry.wowWord then
        lines[#lines + 1] = GREEN .. "[" .. T.LEARNED .. "] " .. escape(entry.wowWord) .. "|r"
    end
    if entry.wow then
        lines[#lines + 1] = GREEN .. "[" .. T.GLOSSARY .. "] " .. escape(entry.wow) .. "|r"
    end
    if entry.untranslatedWow then
        lines[#lines + 1] = GREY .. T.WOW_UNTRANSLATED .. "|r"
    end
    local max = db.maxLines or 4
    for i = 1, math.min(#entry.defs, max) do
        lines[#lines + 1] = WHITE .. escape(entry.defs[i]) .. "|r"
    end
    return table.concat(lines, "\n")
end

function UI.FormatNotFound(word)
    return GOLD .. escape(word) .. "|r\n" .. GREY .. ns.T.NOT_FOUND .. "|r"
end

local popup, highlight, reader

local function getPopup()
    if popup then return popup end
    popup = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    popup:SetFrameStrata("TOOLTIP")
    popup:SetClampedToScreen(true)
    popup:EnableMouse(false)
    backdrop(popup)
    popup.text = popup:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(popup.text)
    popup.text:SetPoint("TOPLEFT", 10, -10)
    popup.text:SetWidth(POPUP_WIDTH - 20)
    popup.text:SetJustifyH("LEFT")
    if popup.text.SetWordWrap then popup.text:SetWordWrap(true) end
    UI.AddDwellBar(popup)
    popup:Hide()
    return popup
end

-- Seconds the lookup key must stay on a word (or tooltip) before it goes to the word list.
UI.DWELL = 2

-- Dwell progress along the bottom edge of frame: fills until the word is added.
function UI.AddDwellBar(frame)
    frame.bar = frame:CreateTexture(nil, "OVERLAY")
    frame.bar:SetPoint("BOTTOMLEFT", 4, 4)
    frame.bar:SetHeight(2)
    frame.bar:Hide()
end

-- progress: 0..1 of the dwell (1: added, green), nil hides the bar.
function UI.SetDwellBar(frame, progress)
    if not (frame and frame.bar) then return end
    if not progress then
        frame.bar:Hide()
        return
    end
    progress = math.max(0, math.min(1, progress))
    frame.bar:SetWidth(math.max(1, (frame:GetWidth() - 8) * progress))
    if progress >= 1 then
        frame.bar:SetColorTexture(0.25, 1, 0.25, 0.9)
    else
        frame.bar:SetColorTexture(1, 0.82, 0, 0.7)
    end
    frame.bar:Show()
end

function UI.SetDwell(progress)
    UI.SetDwellBar(popup, progress)
end

local function atlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) and name or nil
end

-- Scroll area built without templates (unnamed template scroll frames create
-- globals on some clients): mouse wheel plus a bar on the right drawn like
-- Blizzard's minimal scroll bar (thin track, bronze thumb sized to the
-- visible share, arrows) where its atlases exist, else a plain gold thumb.
-- The bar hides when everything fits. Anchor the returned ScrollFrame; child
-- is its content.
local STEP = 40
function UI.ScrollArea(parent, child)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetScrollChild(child)
    local minimal = atlas("minimal-scrollbar-small-thumb-middle") and atlas("minimal-scrollbar-arrow-top")
    local width = minimal and 8 or 10

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetWidth(width)
    holder:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, 0)
    holder:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 0)
    local track = CreateFrame("Button", nil, holder)
    track:SetWidth(width)
    track:SetPoint("TOP", 0, minimal and -19 or 0)
    track:SetPoint("BOTTOM", 0, minimal and 19 or 0)
    local thumb = CreateFrame("Button", nil, track)
    thumb:SetWidth(width)

    -- Three-piece art (top cap, stretched middle, bottom cap) filling frame.
    local function pieces(frame, prefix, layer)
        local function tex(name)
            local t = frame:CreateTexture(nil, layer)
            t:SetAtlas(atlas("!" .. name) or name, true)
            return t
        end
        local top, bottom = tex(prefix .. "-top"), tex(prefix .. "-bottom")
        top:SetPoint("TOPLEFT")
        bottom:SetPoint("BOTTOMLEFT")
        local mid = tex(prefix .. "-middle")
        mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
        mid:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
    end
    if minimal then
        pieces(track, "minimal-scrollbar-track", "BACKGROUND")
        pieces(thumb, "minimal-scrollbar-small-thumb", "ARTWORK")
    else
        local bg = track:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, 0.08)
        local fg = thumb:CreateTexture(nil, "ARTWORK")
        fg:SetAllPoints()
        fg:SetColorTexture(1, 0.82, 0, 0.6)
    end

    local function range()
        return math.max(0, (child:GetHeight() or 0) - (scroll:GetHeight() or 0))
    end
    local function layout()
        local max, total = range(), child:GetHeight() or 0
        local th = track:GetHeight() or 0
        local h = th
        if total > 0 then h = math.max(23, math.min(th, th * (scroll:GetHeight() or 0) / total)) end
        thumb:SetHeight(h)
        local offset = max > 0 and (th - h) * (scroll:GetVerticalScroll() or 0) / max or 0
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", track, "TOP", 0, -offset)
    end
    local function setValue(v)
        v = math.max(0, math.min(range(), v or 0))
        scroll:SetVerticalScroll(v)
        layout()
    end
    local function sync()
        local max = range()
        holder:SetShown(max > 0)
        setValue(math.min(scroll:GetVerticalScroll() or 0, max))
    end
    local function scrollBy(delta)
        setValue((scroll:GetVerticalScroll() or 0) + delta)
    end

    -- Drag the thumb; click the track to page.
    thumb:SetScript("OnMouseDown", function(self)
        local _, y = GetCursorPosition()
        self.dragY, self.dragValue = y / self:GetEffectiveScale(), scroll:GetVerticalScroll() or 0
        self:SetScript("OnUpdate", function()
            local _, cy = GetCursorPosition()
            local free = (track:GetHeight() or 0) - (thumb:GetHeight() or 0)
            if free > 0 then
                setValue(self.dragValue + (self.dragY - cy / self:GetEffectiveScale()) * range() / free)
            end
        end)
    end)
    thumb:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    track:SetScript("OnClick", function()
        local _, y = GetCursorPosition()
        y = y / track:GetEffectiveScale()
        local page = scroll:GetHeight() or STEP
        scrollBy((y > (thumb:GetTop() or 0)) and -page or page)
    end)

    if minimal then
        local function arrow(dir, point)
            local b = CreateFrame("Button", nil, holder)
            b:SetSize(17, 11)
            b:SetPoint(point)
            local name = "minimal-scrollbar-arrow-" .. dir
            b:SetNormalAtlas(name)
            if atlas(name .. "-over") then b:SetHighlightAtlas(name .. "-over") end
            if atlas(name .. "-down") then b:SetPushedAtlas(name .. "-down") end
            b:SetScript("OnClick", function() scrollBy(dir == "top" and -STEP or STEP) end)
        end
        arrow("top", "TOP")
        arrow("bottom", "BOTTOM")
    end

    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) scrollBy(-delta * STEP) end)
    scroll:SetScript("OnSizeChanged", sync)
    -- Sizes are only final after layout: measure again on the next frame.
    scroll:SetScript("OnShow", function()
        sync()
        if C_Timer then C_Timer.After(0, sync) end
    end)
    child:HookScript("OnSizeChanged", sync)
    holder:Hide()
    scroll.bar, scroll.thumb, scroll.Sync, scroll.ScrollTo = holder, thumb, sync, setValue
    return scroll
end
local function getHighlight()
    if highlight then return highlight end
    highlight = CreateFrame("Frame", nil, UIParent)
    highlight:SetFrameStrata("TOOLTIP")
    highlight:EnableMouse(false)
    local tex = highlight:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    tex:SetColorTexture(1, 0.82, 0, 0.28)
    highlight:Hide()
    return highlight
end

-- Shows text in the popup. anchor: { rect = {...} } or { frame = f }.
-- progress: dwell bar (UI.SetDwell); nil hides it.
function UI.ShowPopup(text, anchor, progress)
    local p = getPopup()
    p.text:SetText(text)
    local w = math.min(POPUP_WIDTH, math.max(120, p.text:GetStringWidth() + 22))
    p.text:SetWidth(w - 20)
    p:SetSize(w, p.text:GetStringHeight() + 20)
    p:ClearAllPoints()
    if anchor and anchor.rect then
        p:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", anchor.rect.left, anchor.rect.top + 6)
    elseif anchor and anchor.frame then
        p:SetPoint("TOPLEFT", anchor.frame, "BOTTOMLEFT", 0, -4)
    else
        local x, y = GetCursorPosition()
        local s = UIParent:GetEffectiveScale()
        p:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / s + 16, y / s + 16)
    end
    UI.SetDwell(progress)
    p:Show()
end

function UI.ShowHighlight(rect)
    local h = getHighlight()
    if not rect then
        h:Hide()
        return
    end
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", rect.left - 1, rect.top)
    h:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", rect.right + 1, rect.bottom)
    h:Show()
end

function UI.Hide()
    if popup then popup:Hide() end
    if highlight then highlight:Hide() end
end

-- WowDict's own frames, recognised by identity (they have no global names).
function UI.IsReader(frame)
    return frame ~= nil and frame == reader
end

function UI.IsOverlay(frame)
    return frame ~= nil and (frame == popup or frame == highlight)
end

function UI.Popup() return popup end
function UI.Highlight() return highlight end
function UI.Reader() return reader end

function UI.IsPopupShown()
    return popup and popup:IsShown()
end

-- Reader --------------------------------------------------------------------


local function getReader()
    if reader then return reader end
    local f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(420, 120)
    f:SetPoint("CENTER", 0, 160)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    backdrop(f, 0.95)

    f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    f.title:SetPoint("TOPLEFT", 10, -8)
    f.title:SetText("WowDict")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetScript("OnClick", function() UI.HideReader() end)

    f.body = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    f.body:SetPoint("TOPLEFT", 12, -26)
    f.body:SetWidth(396)
    f.body:SetJustifyH("LEFT")
    f.body:SetJustifyV("TOP")
    if f.body.SetWordWrap then f.body:SetWordWrap(true) end
    f:Hide()
    UI.CloseOnEscape(f)
    f:SetScript("OnHide", function() UI.Hide() end)
    reader = f
    return f
end

-- Splits text into tokens across lines: { {line=, words={...}, index=, s=, e=}, ... }
function UI.BuildTokens(text)
    local out = {}
    local lineNo = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        lineNo = lineNo + 1
        local tokens = Hit.Tokenize(line)
        local words = {}
        for i, t in ipairs(tokens) do words[i] = t.text end
        for i, t in ipairs(tokens) do
            out[#out + 1] = { line = lineNo, lineText = line, words = words, index = i, s = t.s, e = t.e, text = t.text }
        end
    end
    return out
end

local function renderReader(f)
    local cur = f.tokens[f.pos]
    local parts = {}
    local lineNo = 0
    for line in (f.plain .. "\n"):gmatch("(.-)\n") do
        lineNo = lineNo + 1
        if cur and cur.line == lineNo then
            line = escape(line:sub(1, cur.s - 1)) .. "|cffffd100" .. escape(line:sub(cur.s, cur.e)) .. "|r"
                .. escape(line:sub(cur.e + 1))
        else
            line = escape(line)
        end
        parts[#parts + 1] = line
    end
    f.body:SetText(table.concat(parts, "\n"))
    f:SetHeight(math.max(60, f.body:GetStringHeight() + 40))
end

function UI.ShowReader(text, title)
    if type(text) ~= "string" or text == "" then return false end
    local f = getReader()
    f.plain = text
    f.tokens = UI.BuildTokens(text)
    f.pos = 0
    f.title:SetText("WowDict" .. (title and (" - " .. title) or ""))
    renderReader(f)
    f:Show()
    return true
end

function UI.HideReader()
    if reader then reader:Hide() end
end

function UI.IsReaderShown()
    return reader and reader:IsShown()
end

-- Moves the reader's current word by delta (gamepad stepping) and shows it.
function UI.StepReader(delta, db)
    local f = reader
    if not (f and f:IsShown() and f.tokens and #f.tokens > 0) then return false end
    local n = #f.tokens
    -- Step, skipping words hidden by a dictionary's difficulty (at most one lap).
    local entry, i, j, tok, filtered
    for _ = 1, n do
        if f.pos < 1 then
            f.pos = delta > 0 and 1 or n
        else
            f.pos = ((f.pos - 1 + delta) % n) + 1
        end
        tok = f.tokens[f.pos]
        entry, i, j, filtered = Dict.LookupAt(tok.words, tok.index)
        if not filtered then break end
    end
    renderReader(f)
    local text
    if entry then
        text = UI.FormatEntry(entry, table.concat(tok.words, " ", i, j), db)
    else
        text = UI.FormatNotFound(tok.text)
    end
    UI.ShowPopup(text, { frame = f })
    return true
end

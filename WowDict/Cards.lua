local _, ns = ...

-- Flashcards: a small movable card that goes through the word list. Each word
-- shows with its pronunciation and the sentence it was found in; the
-- translation appears a few seconds later, so there is time to recall it.
-- db.cards (seconds): interval = a new word every ..., show = how long each
-- stays (0 = until the next), reveal = delay before the translation.
-- Pointing at the card holds it (once the translation is out) and shows the
-- answer buttons, which decide how often the word comes back
-- (Wordbook.NextReview). Click: translation now, then the dictionary entry;
-- right-click: settings; drag: move.
local UI, Wordbook = ns.UI, ns.Wordbook
local Cards = {}
ns.Cards = Cards

-- Choices offered in the settings.
Cards.INTERVALS = { 5, 10, 15, 20, 30, 45, 60, 120, 180, 300, 600 }
Cards.SHOW = { 3, 5, 8, 10, 15, 20, 30, 45, 60, 0 }
Cards.REVEAL = { 0, 1, 2, 3, 4, 5, 6, 8, 10, 15, 20, 30 }

local WIDTH, PAD, GAP = 260, 12, 4
local FADE = 0.3
local LAYOUT_INTERVAL = 0.2
local MAX_MEANINGS, MAX_LINES = 3, 4

local driver, card
local running = false
-- Word on the card (nil: the list is empty), seconds since it came up, and
-- how far the translation has faded in (0..1).
local key, clock, shown = nil, 0, 0
local revealed = false
local sinceLayout = 0

-- Seconds the word is visible, and seconds before its translation appears:
-- at the latest halfway, so it can always be read.
function Cards.Timing()
    local db = ns.db.cards
    local visible = db.interval
    if db.show > 0 and db.show < visible then visible = db.show end
    return visible, math.min(db.reveal, visible / 2)
end

local function place()
    local db = ns.db.cards
    card:ClearAllPoints()
    if db.x and db.y then
        card:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.x, db.y)
    else
        card:SetPoint("TOP", UIParent, "TOP", 0, -160)
    end
end

-- Stacks the texts. The translation takes its space before it shows, so the
-- card does not change size. Repeated while the card is up: text heights
-- change when the bundled font finishes loading.
local function layout()
    local y = PAD
    for _, fs in ipairs(card.texts) do
        if (fs:GetText() or "") ~= "" then
            fs:SetPoint("TOPLEFT", PAD, -y)
            y = y + fs:GetStringHeight() + GAP
        end
    end
    card:SetHeight(y - GAP + PAD)
end

local function textButton(parent, color, onClick)
    local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(WIDTH / 2, 24)
    UI.Backdrop(b)
    b.label = b:CreateFontString(nil, "ARTWORK")
    UI.ApplyFont(b.label, 12)
    b.label:SetTextColor(color[1], color[2], color[3])
    b.label:SetPoint("CENTER")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 4, -4)
    hl:SetPoint("BOTTOMRIGHT", -4, 4)
    hl:SetColorTexture(1, 1, 1, 0.12)
    b:SetScript("OnClick", onClick)
    return b
end

local function create()
    local f = CreateFrame("Button", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(WIDTH, 60)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    -- Keep room for the answer buttons below the card.
    if f.SetClampRectInsets then f:SetClampRectInsets(0, 0, 0, -24) end
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        ns.db.cards.x, ns.db.cards.y = self:GetLeft(), self:GetTop()
        -- Anchored by its top so that a taller card grows downward.
        place()
    end)
    f:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns.Options.Open()
        elseif key and not revealed then
            revealed = true
        else
            ns.Lookup.OpenWord(key)
        end
    end)
    UI.Backdrop(f, 0.88)

    -- The texts fade between words; the card itself only when it comes and goes.
    f.content = CreateFrame("Frame", nil, f)
    f.content:SetAllPoints()
    local function text(size, width)
        local fs = f.content:CreateFontString(nil, "ARTWORK")
        UI.ApplyFont(fs, size)
        fs:SetWidth(width)
        fs:SetJustifyH("LEFT")
        fs:SetJustifyV("TOP")
        if fs.SetWordWrap then fs:SetWordWrap(true) end
        if fs.SetMaxLines then fs:SetMaxLines(MAX_LINES) end
        return fs
    end
    local width = WIDTH - 2 * PAD
    f.word = text(18, width - 16) -- clear of the close button
    f.word:SetTextColor(1, 0.82, 0)
    f.phonetic = text(12, width)
    f.phonetic:SetTextColor(0.62, 0.62, 0.62)
    f.context = text(12, width)
    f.context:SetTextColor(0.75, 0.75, 0.75)
    f.meaning = text(14, width)
    f.meaning:SetTextColor(1, 1, 1)
    f.texts = { f.word, f.phonetic, f.context, f.meaning }

    f.controls = CreateFrame("Frame", nil, f)
    f.controls:SetSize(WIDTH, 24)
    f.controls:SetPoint("TOPLEFT", f, "BOTTOMLEFT")
    f.again = textButton(f.controls, { 1, 0.62, 0.25 }, function() Cards.Answer(false) end)
    f.again:SetPoint("LEFT")
    f.known = textButton(f.controls, { 0.25, 1, 0.25 }, function() Cards.Answer(true) end)
    f.known:SetPoint("RIGHT")
    f.controls:Hide()

    f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.close:SetSize(20, 20)
    f.close:SetPoint("TOPRIGHT", -3, -3)
    f.close:SetScript("OnClick", function() Cards.SetEnabled(false) end)
    f.close:Hide()

    UI.AddDwellBar(f)
    f:Hide()
    return f
end

-- Puts the next word on the card.
function Cards.Next()
    ns.EnsureDict()
    if not card then
        card = create()
        place()
    end
    local T, db = ns.T, ns.db
    key, clock, shown, revealed = Wordbook.NextReview(key), 0, 0, false
    local meaning, phonetic, context
    if key then
        Wordbook.MarkShown(key)
        local lines
        lines, phonetic = Wordbook.Meanings(key)
        meaning = table.concat(lines, "\n", 1, math.min(#lines, MAX_MEANINGS))
        if meaning == "" then meaning = ns.TargetLanguage() and T.NOT_FOUND or T.NO_TARGET end
        context = db.cards.context and Wordbook.Get(key).ctx
    else
        meaning, revealed = T.WORDBOOK_EMPTY, true
    end
    card.word:SetText(UI.Escape(key or ""))
    card.phonetic:SetText(phonetic and db.phonetic and UI.Escape("[" .. phonetic .. "]") or "")
    card.context:SetText(UI.Escape(context or ""))
    card.meaning:SetText(UI.Escape(meaning))
    card.again.label:SetText(T.CARD_AGAIN)
    card.known.label:SetText(T.CARD_KNOWN)
    layout()
    sinceLayout = 0
end

-- The user's answer for the word on the card; goes on to the next word.
function Cards.Answer(known)
    Wordbook.Answer(key, known)
    Cards.Next()
end

local function onUpdate(_, dt)
    if ns.db.cards.hideInCombat and InCombatLockdown() then
        if card then card:Hide() end
        return
    end
    if not card then Cards.Next() end
    local visible, delay = Cards.Timing()
    local hovered = card:IsShown() and (card:IsMouseOver() or (card.controls:IsShown() and card.controls:IsMouseOver()))
    if hovered then
        -- Held: time only runs until the card has faded in and the translation is out.
        local hold = math.max(delay, FADE)
        if clock < hold then clock = math.min(hold, clock + dt) end
    else
        clock = clock + dt
        if clock >= ns.db.cards.interval then
            Cards.Next()
        end
    end
    if clock >= visible and not hovered then
        card:Hide()
        return
    end

    if clock >= delay then revealed = true end
    if revealed then shown = math.min(1, shown + dt / FADE) end
    card.meaning:SetAlpha(shown)
    UI.SetDwellBar(card, not revealed and clock / delay or nil)
    card.controls:SetShown(hovered and key ~= nil)
    card.close:SetShown(hovered)

    local gap = visible < ns.db.cards.interval
    local alpha = math.min(1, clock / FADE)
    if gap and not hovered then alpha = math.min(alpha, (visible - clock) / FADE) end
    card:SetAlpha(gap and alpha or 1)
    card.content:SetAlpha(gap and 1 or alpha)
    sinceLayout = sinceLayout + dt
    if sinceLayout >= LAYOUT_INTERVAL then
        sinceLayout = 0
        layout()
    end
    card:Show()
end

-- Starts or stops the cards per db.cards.enabled. The other settings are
-- read as the cards run.
function Cards.Update()
    local on = ns.db.cards.enabled
    if on == running then return end
    running = on
    if on then
        driver = driver or CreateFrame("Frame", nil, UIParent)
        if card then Cards.Next() end
        driver:SetScript("OnUpdate", onUpdate)
    else
        driver:SetScript("OnUpdate", nil)
        if card then card:Hide() end
        key = nil
    end
end

function Cards.SetEnabled(on)
    ns.db.cards.enabled = on and true or false
    Cards.Update()
end

function Cards.Toggle()
    Cards.SetEnabled(not ns.db.cards.enabled)
end

-- Wordbook.lua calls this after the word list changes: the word on the card
-- may be gone, or the list no longer empty. Also while combat hides the card;
-- once its display time is over, the next word comes at the interval anyway.
function Cards.OnWordbookChanged()
    if not (running and card) or Wordbook.Has(key) then return end
    local visible = Cards.Timing()
    if (card:IsShown() or clock < visible) and (key or Wordbook.Count() > 0) then
        Cards.Next()
    end
end

function Cards.Card() return card end

-- Word on the card, or nil.
function Cards.Word() return key end

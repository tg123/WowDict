local _, ns = ...

-- Word-under-cursor engine. Text layout is recomputed with a measuring
-- function so the pure parts (escape stripping, wrapping, locating) can be
-- unit tested without the game client.
local Hit = {}
ns.Hit = Hit

-- Removes WoW escape sequences, keeping visible text. Textures/atlases become
-- a single placeholder character so word positions stay roughly aligned.
function Hit.StripEscapes(text)
    text = text:gsub("||", "\1")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|cn[^:]-:", "")
    text = text:gsub("|r", "")
    -- Openers and closers separately: combat log links nest.
    text = text:gsub("|H.-|h", "")
    text = text:gsub("|h", "")
    text = text:gsub("|T.-|t", "\2")
    text = text:gsub("|A.-|a", "\2")
    text = text:gsub("|K.-|k", "\2")
    text = text:gsub("|n", "\n")
    text = text:gsub("|4[^:]*:([^;]*);", "%1")
    text = text:gsub("|.", "")
    text = text:gsub("\1", "|")
    return text
end

-- Word tokens of a line: { {s=, e=, text=}, ... } with byte offsets (see Text.lua).
function Hit.Tokenize(line)
    return ns.Text.Tokenize(line)
end

-- Greedy word wrap mirroring the client: break at spaces when the line would
-- exceed width; explicit newlines always break. An overlong word is split
-- between characters when nonSpaceWrap is set (chat frames), otherwise it
-- overflows its own line. Returns { {s=, e=}, ... }.
function Hit.Layout(text, width, measure, wrap, nonSpaceWrap)
    local lines = {}
    local pos = 1
    local n = #text
    -- Last byte of the longest prefix of text[from..to] that fits (at least one character).
    local function fitPrefix(from, to)
        local best
        local j = from
        while j <= to do
            local k = j
            while k < to and text:byte(k + 1) >= 128 and text:byte(k + 1) < 192 do k = k + 1 end
            if best and measure(text:sub(from, k)) > width + 0.5 then break end
            best = k
            j = k + 1
        end
        return best
    end
    while pos <= n + 1 do
        local nl = text:find("\n", pos, true)
        local pEnd = (nl or (n + 1)) - 1
        if not wrap or not width or width <= 0 then
            lines[#lines + 1] = { s = pos, e = pEnd }
        else
            local lineStart = pos
            local lastFit = nil
            local i = pos
            while i <= pEnd + 1 do
                local sp = text:find(" ", i, true)
                local wordEnd = (sp and sp <= pEnd) and sp - 1 or pEnd
                local fits = measure(text:sub(lineStart, wordEnd)) <= width + 0.5
                if fits or (not lastFit and not nonSpaceWrap) then
                    lastFit = wordEnd
                    if wordEnd >= pEnd then break end
                    i = wordEnd + 2
                elseif lastFit then
                    lines[#lines + 1] = { s = lineStart, e = lastFit }
                    lineStart = lastFit + 2
                    lastFit = nil
                    i = lineStart
                else
                    local cut = fitPrefix(lineStart, wordEnd)
                    lines[#lines + 1] = { s = lineStart, e = cut }
                    lineStart = cut + 1
                    i = lineStart
                end
            end
            lines[#lines + 1] = { s = lineStart, e = pEnd }
        end
        if not nl then break end
        pos = nl + 1
    end
    return lines
end

-- The client's own breaks, in Layout's format. count(s) returns the client's
-- line count for s; greedy wrapping of a prefix breaks its words exactly as
-- the full text does, so a binary search over word ends finds each break.
function Hit.ClientLayout(text, count)
    local lines = {}
    local pos = 1
    local n = #text
    while pos <= n + 1 do
        local nl = text:find("\n", pos, true)
        local pEnd = (nl or (n + 1)) - 1
        local starts, ends, rows = {}, {}, {}
        for s, e in text:sub(pos, pEnd):gmatch("()%S+()") do
            starts[#starts + 1], ends[#ends + 1] = pos + s - 1, pos + e - 2
        end
        local function rowOf(j)
            rows[j] = rows[j] or count(text:sub(pos, ends[j]))
            return rows[j]
        end
        local i, lineStart = 1, pos
        while i <= #starts do
            local row = rowOf(i)
            local lo, hi = i, #starts
            while lo < hi do
                local mid = math.floor((lo + hi + 1) / 2)
                if rowOf(mid) <= row then lo = mid else hi = mid - 1 end
            end
            if lo == #starts then break end
            lines[#lines + 1] = { s = lineStart, e = ends[lo] }
            i = lo + 1
            lineStart = starts[i]
        end
        lines[#lines + 1] = { s = lineStart, e = pEnd }
        if not nl then break end
        pos = nl + 1
    end
    return lines
end

-- params: text, width, height, lineHeight, spacing, justifyH, justifyV, wrap, nonSpaceWrap, measure
-- Optional: lines (precomputed Layout), linePitch (distance between line
-- tops; defaults to lineHeight + spacing), textHeight (height of all lines).
-- x, y: cursor offset from the text box's top-left (y grows downward).
-- Returns { line = plain line text, tokens = {...}, index = n, x1, x2, y1, y2 } or nil.
function Hit.Locate(p, x, y)
    local measure = p.measure
    local lines = p.lines or Hit.Layout(p.text, p.width, measure, p.wrap, p.nonSpaceWrap)
    local lineH = p.lineHeight
    local spacing = p.spacing or 0
    local pitch = p.linePitch or (lineH + spacing)
    local textH = p.textHeight or (#lines * pitch - spacing)
    local top = 0
    local boxH = p.height or textH
    if boxH > textH then
        if p.justifyV == "MIDDLE" then
            top = (boxH - textH) / 2
        elseif p.justifyV == "BOTTOM" then
            top = boxH - textH
        end
    end
    local row = math.floor((y - top) / pitch) + 1
    -- The last line is lineH tall even when lines advance by less.
    if row > #lines and y - top < (#lines - 1) * pitch + lineH then row = #lines end
    if y < top or row < 1 or row > #lines then return nil end
    local ln = lines[row]
    local lineText = p.text:sub(ln.s, ln.e)
    local lineW = measure(lineText)
    local left = 0
    local boxW = p.width or lineW
    if p.justifyH == "CENTER" then
        left = (boxW - lineW) / 2
    elseif p.justifyH == "RIGHT" then
        left = boxW - lineW
    end
    local tokens = Hit.Tokenize(lineText)
    for idx, t in ipairs(tokens) do
        local x1 = left + measure(lineText:sub(1, t.s - 1))
        local x2 = left + measure(lineText:sub(1, t.e))
        if x >= x1 and x <= x2 then
            local y1 = top + (row - 1) * pitch
            local hit = {
                line = lineText, tokens = tokens, index = idx,
                -- Whole plain text and the hovered byte in it (wrapped rows are fragments).
                text = p.text, pos = ln.s + t.s - 1,
                x1 = x1, x2 = x2, y1 = y1,
                y2 = y1 + (row == #lines and lineH or math.min(lineH, pitch)),
            }
            -- Chinese has no spaces: keep per-character positions so the
            -- lookup can segment around the character under the cursor.
            local token = lineText:sub(t.s, t.e)
            if token:find("[\228-\233]") then
                local chars, pos = {}, nil
                for start, ch in ns.Text.Chars(token) do
                    local b = t.s + start - 1
                    local cx1 = left + measure(lineText:sub(1, b - 1))
                    local cx2 = left + measure(lineText:sub(1, b + #ch - 1))
                    chars[#chars + 1] = { ch = ch, x1 = cx1, x2 = cx2 }
                    if not pos and x <= cx2 then pos, hit.pos = #chars, ln.s + b - 1 end
                end
                hit.chars, hit.charIndex = chars, pos or #chars
            end
            return hit
        end
    end
    return nil
end

-- Screen rect of characters i..j of a CJK hit (fs-local x/y -> UIParent units).
function Hit.CharRect(hit, i, j)
    if not (hit.chars and hit.rect and hit.chars[i] and hit.chars[j]) then return hit.rect end
    local k = (hit.rect.right - hit.rect.left) / math.max(1e-6, hit.x2 - hit.x1)
    return {
        left = hit.rect.left + (hit.chars[i].x1 - hit.x1) * k,
        right = hit.rect.left + (hit.chars[j].x2 - hit.x1) * k,
        top = hit.rect.top, bottom = hit.rect.bottom,
    }
end

-- In-game adapter ---------------------------------------------------------

local measurer, measureFS, probeFS

local function getMeasurer()
    if not measurer then
        -- Shown but invisible and off-screen: hidden FontStrings may skip layout.
        measurer = CreateFrame("Frame", nil, UIParent)
        measurer:SetSize(1, 1)
        measurer:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 100, -100)
        measurer:SetAlpha(0)
        measureFS = measurer:CreateFontString(nil, "ARTWORK")
        measureFS:SetPoint("TOPLEFT")
        if measureFS.SetWordWrap then measureFS:SetWordWrap(false) end
    end
    return measureFS
end

local function isSecret(v)
    return issecretvalue and issecretvalue(v)
end
Hit.IsSecret = isSecret

-- Asks a wrapping twin of the hovered FontString where the client breaks
-- lines (the hovered one is never touched). nil when it can't tell.
local function clientLayout(plain, width, font, size, flags, textScale, spacing)
    getMeasurer()
    if not probeFS then
        probeFS = measurer:CreateFontString(nil, "ARTWORK")
        probeFS:SetPoint("TOPLEFT")
        if probeFS.SetWordWrap then probeFS:SetWordWrap(true) end
        if probeFS.SetNonSpaceWrap then probeFS:SetNonSpaceWrap(false) end
    end
    local p = probeFS
    if not p.GetNumLines then return nil end
    p:SetFont(font, size, flags)
    if p.SetTextScale then p:SetTextScale(textScale) end
    if p.SetSpacing then p:SetSpacing(spacing) end
    p:SetWidth(width)
    local ok = true
    local lines = Hit.ClientLayout(plain, function(s)
        p:SetText((s:gsub("\2", "W")))
        local c = p:GetNumLines()
        if type(c) ~= "number" or isSecret(c) or c < 1 then ok = false return 1 end
        return c
    end)
    p:SetText("")
    return ok and lines or nil
end

-- Lightweight per-FontString cache: re-layout only when text/size/font change.
local lastKey, lastPlain, lastLayoutKey, lastLines

-- Returns hit (see Hit.Locate) plus screen rect info, or nil.
-- cx, cy: cursor in absolute screen pixels (GetCursorPosition()).
function Hit.FromFontString(fs, cx, cy)
    if not fs or (fs.IsForbidden and fs:IsForbidden()) then return nil end
    if not fs:IsVisible() then return nil end
    local text = fs:GetText()
    if type(text) ~= "string" or isSecret(text) or text == "" then return nil end
    local scale = fs:GetEffectiveScale()
    local okRect, left, bottom, w, h = pcall(fs.GetRect, fs)
    if not okRect or not left or isSecret(left) or isSecret(w) then return nil end
    local right, top = left + w, bottom + h
    local x, y = cx / scale, cy / scale
    if x < left or x > right or y < bottom or y > top then return nil end

    local font, size, flags = fs:GetFont()
    if not font then return nil end
    local textScale = fs.GetTextScale and fs:GetTextScale() or 1
    local m = getMeasurer()
    m:SetFont(font, size, flags)
    if m.SetTextScale then m:SetTextScale(textScale) end

    local key = text .. "\0" .. font .. size .. (flags or "")
    local plain
    if key == lastKey then
        plain = lastPlain
    else
        plain = Hit.StripEscapes(text)
        lastKey, lastPlain = key, plain
    end
    local function measure(s)
        if s == "" then return 0 end
        m:SetText((s:gsub("\2", "W")))
        return m:GetStringWidth()
    end
    m:SetText("Ay")
    local lineH = m:GetStringHeight()
    local wrap = true
    if fs.CanWordWrap then wrap = fs:CanWordWrap() end
    local width = right - left
    local spacing = fs.GetSpacing and fs:GetSpacing() or 0
    local nonSpaceWrap = fs.CanNonSpaceWrap and fs:CanNonSpaceWrap() or false

    -- The client's own layout: re-deriving the line pitch from one measured
    -- line drifts on long text, picking words from a neighbouring line.
    local clientLines = fs.GetNumLines and fs:GetNumLines()
    if type(clientLines) ~= "number" or isSecret(clientLines) or clientLines < 1 then clientLines = nil end
    local clientH = fs:GetStringHeight()
    if type(clientH) ~= "number" or isSecret(clientH) or clientH <= 0 then clientH = nil end

    local layoutKey = key .. "\0" .. textScale .. "\0" .. width .. "\0" .. tostring(wrap) .. tostring(nonSpaceWrap)
        .. "\0" .. tostring(clientLines)
    local lines
    if layoutKey == lastLayoutKey then
        lines = lastLines
    else
        -- Our measured wrap can disagree with the client's by rounding, so
        -- take the client's breaks; chat's character splits keep our layout.
        if wrap and not nonSpaceWrap and width > 0 then
            lines = clientLayout(plain, width, font, size, flags, textScale, spacing)
        end
        lines = lines or Hit.Layout(plain, width, measure, wrap, nonSpaceWrap)
        lastLayoutKey, lastLines = layoutKey, lines
    end
    local n = clientLines or #lines
    -- The first line is lineH tall; each further one adds a pitch.
    local pitch = clientH and n >= 2 and (clientH - lineH) / (n - 1) or nil
    if pitch and pitch <= 0 then pitch = nil end

    local hit = Hit.Locate({
        text = plain, width = width, height = top - bottom,
        lineHeight = lineH, spacing = spacing,
        justifyH = fs:GetJustifyH(), justifyV = fs:GetJustifyV(),
        wrap = wrap, measure = measure, nonSpaceWrap = nonSpaceWrap,
        lines = lines, linePitch = pitch, textHeight = pitch and clientH or nil,
    }, x - left, top - y)
    if not hit then return nil end
    hit.fontString = fs
    hit.fullText = plain
    -- Screen rect of the word in UIParent units, for the highlight.
    local k = scale / UIParent:GetEffectiveScale()
    hit.rect = {
        left = (left + hit.x1) * k, right = (left + hit.x2) * k,
        top = (top - hit.y1) * k, bottom = (top - hit.y2) * k,
    }
    return hit
end

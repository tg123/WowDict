-- Minimal WoW API stubs for running WowDict outside the client.
-- Frames are plain tables with explicit geometry (set via Stub.Place) and a
-- monospace font model: every character is size/2 units wide.

Stub = {}

local Object = {}
-- Fields the addon probes for that must read as absent on stub widgets.
local ABSENT = { Text = true, text = true, NumLines = true }
Object.__index = function(self, k)
    local v = rawget(Object, k)
    if v ~= nil then return v end
    if ABSENT[k] or type(k) ~= "string" or not k:find("^[A-Z]") then return nil end
    -- Unknown widget methods are no-ops.
    return function() end
end

Stub.frames = {}

local function new(kind, name, parent)
    local o = setmetatable({
        _type = kind, _name = name, _parent = parent, _children = {}, _regions = {},
        _shown = true, _scale = 1, _scripts = {}, _events = {},
    }, Object)
    if parent and kind ~= "FontString" and kind ~= "Texture" then
        table.insert(parent._children, o)
    end
    if name then _G[name] = o end
    table.insert(Stub.frames, o)
    return o
end
Stub.New = new

function Stub.Fire(event, ...)
    for _, f in ipairs(Stub.frames) do
        if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
    end
end

function Stub.Tick(dt)
    for _, f in ipairs(Stub.frames) do
        if f._scripts.OnUpdate then f._scripts.OnUpdate(f, dt or 1) end
    end
end

function Object:GetObjectType() return self._type end
function Object:GetName() return self._name end
function Object:GetParent() return self._parent end
function Object:IsForbidden() return self._forbidden or false end
function Object:Show()
    local was = self._shown
    self._shown = true
    if not was and self._scripts.OnShow then self._scripts.OnShow(self) end
end
function Object:Hide()
    local was = self._shown
    self._shown = false
    if was and self._scripts.OnHide then self._scripts.OnHide(self) end
end
function Object:SetShown(v) if v then self:Show() else self:Hide() end end
function Object:IsShown() return self._shown end
function Object:IsVisible()
    if not self._shown then return false end
    if self._parent then return self._parent:IsVisible() end
    return true
end
function Object:GetEffectiveScale() return self._scale end
function Object:SetScript(k, f) self._scripts[k] = f end
function Object:GetScript(k) return self._scripts[k] end
function Object:RegisterEvent(e) self._events[e] = true end
function Object:UnregisterEvent(e) self._events[e] = nil end
function Object:GetChildren() return unpack(self._children) end
function Object:GetRegions() return unpack(self._regions) end
local function measurable(self)
    if self._restricted then error("Can't measure restricted regions") end
end
function Object:GetLeft() measurable(self) return self._l end
function Object:GetTop() measurable(self) return self._t end
function Object:GetRight() measurable(self) return self._l and self._l + self._w end
function Object:GetBottom() measurable(self) return self._t and self._t - self._h end
function Object:GetRect()
    measurable(self)
    if not self._l then return nil end
    return self._l, self._t - self._h, self._w, self._h
end
function Object:GetWidth() measurable(self) return self._w or 0 end
function Object:GetHeight() return self._h or 0 end
function Object:SetWidth(w) self._w = w end
function Object:SetHeight(h) self._h = h end
function Object:SetSize(w, h) self._w, self._h = w, h end
function Object:SetChecked(v) self._checked = v end
function Object:GetChecked() return self._checked end
function Object:SetPoint(...) self._point = { ... } end
function Object:ClearAllPoints() self._point = nil end

function Object:CreateFontString(name, _, template)
    local fs = new("FontString", name, self)
    table.insert(self._regions, fs)
    fs._font, fs._size, fs._flags = "Fonts\\FRIZQT__.TTF", 12, ""
    fs._text = nil
    fs._justifyH, fs._justifyV = "CENTER", "MIDDLE"
    fs._wrap = true
    fs._template = template
    return fs
end
function Object:CreateTexture()
    local t = new("Texture", nil, self)
    table.insert(self._regions, t)
    return t
end

-- FontString
function Object:SetText(t) self._text = t end
function Object:GetText() return self._text end
function Object:SetFont(f, s, fl) self._font, self._size, self._flags = f, s, fl return true end
function Object:SetAlpha(a) self._alpha = a end
function Object:GetFont() return self._font, self._size, self._flags end
function Object:SetJustifyH(j) self._justifyH = j end
function Object:SetJustifyV(j) self._justifyV = j end
function Object:GetJustifyH() return self._justifyH end
function Object:GetJustifyV() return self._justifyV end
function Object:SetWordWrap(w) self._wrap = w end
function Object:CanWordWrap() return self._wrap end
function Object:GetSpacing() return self._spacing or 0 end
function Object:GetStringWidth()
    local t = self._text or ""
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local widest = 0
    for line in (t .. "\n"):gmatch("(.-)\n") do
        widest = math.max(widest, #line * (self._size or 12) / 2)
    end
    return widest
end
-- Client wrapping: greedy at spaces within the width less Stub.wrapSlack, so
-- every wrapping FontString can break earlier than the unwrapped measurer predicts.
function Object:GetNumLines()
    local t = (self._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local width = self._wrap and self._w and self._w - Stub.wrapSlack
    local per = (self._size or 12) / 2
    local n = 0
    for para in (t .. "\n"):gmatch("(.-)\n") do
        n = n + 1
        if width then
            local len = 0
            for word in para:gmatch("%S+") do
                local wl = #word * per
                if len == 0 then
                    len = wl
                elseif len + per + wl <= width + 0.5 then
                    len = len + per + wl
                else
                    n, len = n + 1, wl
                end
            end
        end
    end
    return n
end
-- Lines advance by size + spacing + _lineGap; a single line is size tall.
function Object:GetStringHeight()
    local n = self:GetNumLines()
    return n * (self._size or 12) + (n - 1) * ((self._spacing or 0) + (self._lineGap or 0))
end

-- Places obj at screen-space left/top with width/height (UI units, scale 1).
function Stub.Place(obj, l, t, w, h)
    obj._l, obj._t, obj._w, obj._h = l, t, w, h
    return obj
end

function Stub.Reset()
    Stub.cursor = { 0, 0 }
    Stub.foci = {}
    Stub.keys = {}
    Stub.chat = {}
    Stub.wrapSlack = 0
end
Stub.Reset()

UIParent = new("Frame", "UIParent")
Stub.Place(UIParent, 0, 1000, 2000, 1000)
WorldFrame = new("Frame", "WorldFrame")

function CreateFrame(kind, name, parent)
    return new(kind or "Frame", name, parent)
end
function GetCursorPosition() return Stub.cursor[1], Stub.cursor[2] end
function GetMouseFoci() return Stub.foci end
function IsAltKeyDown() return Stub.keys.ALT or false end
function IsControlKeyDown() return Stub.keys.CTRL or false end
function IsShiftKeyDown() return Stub.keys.SHIFT or false end
function InCombatLockdown() return false end
function GetLocale() return Stub.locale or "enUS" end
SlashCmdList = {}
C_Timer = { After = function(_, f) f() end }
C_AddOns = {
    LoadAddOn = function(name)
        if Stub.loadAddOn then return Stub.loadAddOn(name) end
        return false, "MISSING"
    end,
}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) table.insert(Stub.chat, msg) end }

function Object:GetCenter() if not self._l then return nil end return self._l + self._w / 2, self._t - self._h / 2 end

for _, kind in ipairs({ "Normal", "Pushed", "Highlight" }) do
    Object["Set" .. kind .. "Texture"] = function(self) self["_" .. kind] = self["_" .. kind] or self:CreateTexture() end
    Object["Get" .. kind .. "Texture"] = function(self) return self["_" .. kind] end
end
function Object:SetAtlas(a) self._atlas = a end
function Object:GetAtlas() return self._atlas end
function Object:SetNormalAtlas(a) self:SetNormalTexture(); self._Normal._atlas = a end
function Object:SetPushedAtlas(a) self:SetPushedTexture(); self._Pushed._atlas = a end
function Object:GetSize() return self._w or 0, self._h or 0 end
function Object:SetVerticalScroll(v) self._vscroll = v end
function Object:GetVerticalScroll() return self._vscroll or 0 end
-- Red-button clients: the close button template carries the 128-redbutton-exit atlas.
local createFrame = CreateFrame
function CreateFrame(kind, name, parent, template)
    local o = createFrame(kind, name, parent, template)
    if template == "UIPanelCloseButton" and Stub.closeAtlas then
        o:SetSize(24, 24)
        o:SetNormalAtlas(Stub.closeAtlas)
        o:SetPushedAtlas(Stub.closeAtlas .. "-pressed")
    end
    return o
end
Stub.closeAtlas = "128-RedButton-Exit"
-- Blizzard's EventRegistry (CallbackRegistry with undefined events allowed).
EventRegistry = { callbacks = {} }
function EventRegistry:RegisterCallback(event, func, owner)
    self.callbacks[event] = self.callbacks[event] or {}
    table.insert(self.callbacks[event], { func = func, owner = owner })
end
function EventRegistry:TriggerEvent(event, ...)
    for _, cb in ipairs(self.callbacks[event] or {}) do cb.func(cb.owner, ...) end
end
function ReloadUI() Stub.reloaded = true end


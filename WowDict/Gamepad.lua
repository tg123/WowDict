local _, ns = ...

-- WoW Forever gamepad UI support. There is no mouse cursor there, so lookups
-- are driven by key bindings (bindable to gamepad buttons): pin the focused
-- element's text (or the visible tooltip) into the reader and step through
-- its words. Everything is feature-detected and read-only, so nothing here
-- runs Blizzard's gamepad navigation code in our tainted context.
local Sources = ns.Sources
local Gamepad = {}
ns.Gamepad = Gamepad

function Gamepad.IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() and true or false
end

local SELECTED_GETTERS = { "GetSelectedButton", "GetCurrentButton", "GetFocusedButton", "GetSelectedFrame" }
local SELECTED_FIELDS = { "selectedButton", "currentButton", "focusedButton" }

-- Best-effort lookup of the element SmartNavigation has selected.
function Gamepad.GetFocusedFrame()
    local nav = SmartNavigation
    if type(nav) ~= "table" then return nil end
    for _, m in ipairs(SELECTED_GETTERS) do
        if type(nav[m]) == "function" then
            local ok, f = pcall(nav[m], nav)
            if ok and type(f) == "table" and f.IsVisible and f:IsVisible() then return f end
        end
    end
    for _, k in ipairs(SELECTED_FIELDS) do
        local f = rawget(nav, k)
        if type(f) == "table" and f.IsVisible and f:IsVisible() then return f end
    end
    return nil
end

-- Text to pin: visible tooltip first (it describes the focused element),
-- then the focused element's own text, then the frame under the cursor.
function Gamepad.GetPinText()
    for _, name in ipairs({ "ItemRefTooltip", "GameTooltip" }) do
        local tip = _G[name]
        if tip and tip:IsVisible() then
            local text = Sources.TooltipText(tip)
            if text then return text, "Tooltip" end
        end
    end
    local focused = Gamepad.GetFocusedFrame()
    if focused then
        local text = Sources.CollectText(focused)
        if text then return text, "Focus" end
    end
    for _, f in ipairs(Sources.MouseFoci()) do
        if f and f ~= WorldFrame then
            local text = Sources.CollectText(f)
            if text then return text, nil end
        end
    end
    return nil
end

std = "lua51"
max_line_length = 140

exclude_files = {
    "WowDict_*_*/**",
    "tools/.cache/**",
    ".release/**",
}

globals = {
    "WowDictDB",
    "SLASH_WOWDICT1",
    "SLASH_WOWDICT2",
    "BINDING_HEADER_WOWDICT",
    "BINDING_NAME_WOWDICT_TOGGLE",
    "BINDING_NAME_WOWDICT_PIN",
    "BINDING_NAME_WOWDICT_NEXT",
    "BINDING_NAME_WOWDICT_PREV",
    "BINDING_NAME_WOWDICT_LOOKUP",
    "BINDING_NAME_WOWDICT_CARDS",
    "BINDING_NAME_WOWDICT_QUIZ",
    SlashCmdList = { fields = { "WOWDICT" } },
}

read_globals = {
    "BackdropTemplateMixin",
    "C_AddOns",
    "C_NamePlate",
    "C_Texture",
    "C_Timer",
    "CreateFrame",
    "DEFAULT_CHAT_FRAME",
    "EventRegistry",
    "GameTooltip",
    "GetCursorPosition",
    "Minimap",
    "GetLocale",
    "GetMouseFoci",
    "GetMouseFocus",
    "InCombatLockdown",
    "InputUtil",
    "InterfaceOptionsFrame_OpenToCategory",
    "InterfaceOptions_AddCategory",
    "IsAltKeyDown",
    "IsControlKeyDown",
    "IsShiftKeyDown",
    "LoadAddOn",
    "ReloadUI",
    "Settings",
    "SmartNavigation",
    "UIParent",
    "WorldFrame",
    "issecretvalue",
    "time",
}

files["WowDict/InGameTests.lua"] = {
    globals = { "SLASH_WOWDICTTEST1", "SLASH_WOWDICTTEST2" },
    read_globals = { "GetBuildInfo", "debugstack", "NUM_CHAT_WINDOWS", "IsAddOnLoaded" },
}
files["ci/**"] = { globals = { "Stub" }, allow_defined_top = true, ignore = { "212" } }
files["ci/wow_stubs.lua"] = { allow_defined_top = true, globals = {
    "CreateFrame", "GetCursorPosition", "GetMouseFoci", "IsAltKeyDown", "IsControlKeyDown",
    "IsShiftKeyDown", "InCombatLockdown", "SlashCmdList", "C_Timer",
    "C_AddOns", "DEFAULT_CHAT_FRAME", "EventRegistry", "GetLocale", "UIParent", "WorldFrame",
} }
files["tests/**"] = {
    globals = { "issecretvalue", "C_NamePlate", "InputUtil", "SmartNavigation", "GameTooltip", "Minimap",
        "Settings", "InCombatLockdown" },
    read_globals = { "Stub", "EventRegistry" },
}

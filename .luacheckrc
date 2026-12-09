-- Globals derived by grepping the addon's Lua files (see docs/retail-parity.md).
std = "lua51"
max_line_length = false
codes = true
exclude_files = { ".release/", "scripts/", "docs/" }
ignore = {
    "212", -- unused argument (event handlers keep their full signatures)
}

-- Written by the addon.
globals = {
    "BrokenCompassQuillBridge",
    "StorytellersToolkitDB",
    "SLASH_STORYTELLERSTOOLKIT1",
    "SLASH_STORYTELLERSTOOLKIT2",
    "SLASH_STORYTELLERSTOOLKIT3",
    "SLASH_STORYTELLERSTOOLKIT4",
    SlashCmdList = { other_fields = true, read_only = false },
    StaticPopupDialogs = { other_fields = true, read_only = false },
}

-- Read from the game client or optional addons.
read_globals = {
    "BrokenCompassCampfireBridge",
    -- Client functions
    "CreateFrame",
    "GetCursorPosition",
    "GetNormalizedRealmName",
    "GetNumGroupMembers",
    "GetTime",
    "IsControlKeyDown",
    "IsInGroup",
    "IsInGuild",
    "IsInRaid",
    "IsShiftKeyDown",
    "SendChatMessage",
    "StaticPopup_Show",
    "StaticPopup_Visible",
    "UnitFullName",
    "UnitIsPlayer",
    "geterrorhandler",
    "issecretvalue",
    "time",
    -- Client tables and frames
    "C_ChatInfo",
    "DEFAULT_CHAT_FRAME",
    "Enum",
    "UIParent",
    "UISpecialFrames",
    -- Optional addons
    "CampfireTalesDB",
    "TRP3_API",
}

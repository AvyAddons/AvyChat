---@type string
local addonName = ...
---@class AvyChat
local ns = select(2, ...)

function ns.Print(...) print("|cff33ccff" .. addonName .. ":|r", ...) end

local frame = CreateFrame("Frame")
---@type table<string, fun(...)>
local events = {}

function events.PLAYER_LOGIN()
	AvyChatDB = AvyChatDB or {}
	for key, value in pairs(ns.DEFAULTS) do
		if type(AvyChatDB[key]) ~= type(value) then AvyChatDB[key] = value end
	end
	ns.db = AvyChatDB
	ns.Options:Init()
	ns.RegisterFilters()
	for event in pairs(events) do
		frame:RegisterEvent(event)
	end
	ns.WatchUnits()
end

-- One full scan after login. QUEST_ACCEPTED and misses in Quest() cover later changes.
function events.QUEST_LOG_UPDATE()
	frame:UnregisterEvent("QUEST_LOG_UPDATE")
	ns.ScanQuests()
end

events.QUEST_ACCEPTED = ns.ScanQuests

events.UPDATE_FACTION = ns.FactionsChanged

function events.NAME_PLATE_UNIT_ADDED(unit) ns.CacheUnit(unit) end

function events.PLAYER_TARGET_CHANGED() ns.CacheUnit("target") end

function events.UPDATE_MOUSEOVER_UNIT() ns.CacheUnit("mouseover") end

-- Mob levels only colour kill XP lines, so the unit events stop at max level or with XP lines off.
---@param level number? defaults to the player's level
function ns.WatchUnits(level)
	local watch = ns.db.xp and (level or UnitLevel("player")) < GetMaxLevelForPlayerExpansion()
	for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" }) do
		if watch then frame:RegisterEvent(event) else frame:UnregisterEvent(event) end
	end
end

-- UnitLevel still returns the old level while this event fires.
function events.PLAYER_LEVEL_UP(level) ns.WatchUnits(level) end

local warned = false

local function CheckLockdown()
	if warned or not C_ChatInfo.InChatMessagingLockdown() then return end
	warned = true
	ns.Print(ns.LOCKDOWN_NOTICE)
end

-- The restriction event fires before a restriction becomes active, so the check waits a frame.
function events.ADDON_RESTRICTION_STATE_CHANGED() C_Timer.After(0, CheckLockdown) end

function events.PLAYER_ENTERING_WORLD() C_Timer.After(0, CheckLockdown) end

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)

SLASH_AVYCHAT1 = "/avychat"
SlashCmdList.AVYCHAT = function() ns.Options:Open() end

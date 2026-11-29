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
	ns.ScanQuests()
	ns.RegisterFilters()
	for event in pairs(events) do
		frame:RegisterEvent(event)
	end
end

events.QUEST_LOG_UPDATE = ns.ScanQuests

function events.NAME_PLATE_UNIT_ADDED(unit) ns.CacheUnit(unit) end

function events.PLAYER_TARGET_CHANGED() ns.CacheUnit("target") end

function events.UPDATE_MOUSEOVER_UNIT() ns.CacheUnit("mouseover") end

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

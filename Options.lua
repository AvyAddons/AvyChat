---@type string
local addonName = ...
---@class AvyChat
local ns = select(2, ...)

---@class AvyChatOptions
local Options = {}
ns.Options = Options

ns.DEFAULTS = {
	loot = true,
	lootOthers = true,
	currency = true,
	reputation = true,
	reputationDetail = false,
	xp = true,
	honor = true,
	skills = true,
	quests = true,
	achievements = true,
}

ns.LOCKDOWN_NOTICE = "Blizzard blocks addons from changing quest and quest reward lines during combat in "
	.. "instances. Those lines stay unshortened until combat ends."

---@class OptionRow
---@field key string
---@field label string
---@field tooltip string?

---@type OptionRow[]
local LAYOUT = {
	{ key = "loot", label = "Your loot" },
	{ key = "lootOthers", label = "Other players' loot", tooltip = "Items and money looted by other players." },
	{ key = "currency", label = "Currency" },
	{ key = "reputation", label = "Reputation" },
	{
		key = "reputationDetail",
		label = "Reputation standing",
		tooltip = "Adds the standing and progress, such as (Honored 3400/12000).",
	},
	{ key = "xp", label = "Experience" },
	{ key = "honor", label = "Honor" },
	{ key = "skills", label = "Skill-ups" },
	{ key = "quests", label = "Quests accepted and completed" },
	{ key = "achievements", label = "Achievements" },
}

function Options:Init()
	local category, layout = Settings.RegisterVerticalLayoutCategory(addonName)
	self.category = category

	layout:AddInitializer(
		CreateSettingsListSectionHeaderInitializer(
			ORANGE_FONT_COLOR:WrapTextInColorCode("Quest lines stay unshortened during instance combat"),
			ns.LOCKDOWN_NOTICE
		)
	)
	layout:AddInitializer(
		CreateSettingsListSectionHeaderInitializer("Shorten", "Your own money is always shortened.")
	)

	for _, row in ipairs(LAYOUT) do
		local setting = Settings.RegisterProxySetting(
			category,
			addonName .. "_" .. row.key,
			Settings.VarType.Boolean,
			row.label,
			ns.DEFAULTS[row.key],
			function() return ns.db[row.key] end,
			function(value)
				ns.db[row.key] = value
				ns.WatchUnits()
			end
		)
		Settings.CreateCheckbox(category, setting, row.tooltip)
	end

	Settings.RegisterAddOnCategory(category)
end

function Options:Open()
	-- OpenSettingsPanel is protected, so addon code cannot call it in combat.
	if InCombatLockdown() then return ns.Print(ERR_NOT_IN_COMBAT) end
	Settings.OpenToCategory(self.category:GetID())
end

---@class AvyChat
local ns = select(2, ...)

-- Chat lines name the faction, and the reputation API looks factions up by ID.
---@type table<string, number>
local factionIDs = {}

local stale = true

function ns.FactionsChanged() stale = true end

-- Only rows the reputation panel has expanded are listed. A name the list lacks
-- is not looked up again until the list changes.
---@param name string
local function FindFaction(name)
	if not stale then return end
	stale = false
	for i = 1, C_Reputation.GetNumFactions() do
		local data = C_Reputation.GetFactionDataByIndex(i)
		if data then factionIDs[data.name] = data.factionID end
	end
	return factionIDs[name]
end

---@param current number
---@param max number
local function Progress(current, max) return ("%s/%s"):format(BreakUpLargeNumbers(current), BreakUpLargeNumbers(max)) end

---@param id number
local function Paragon(id)
	if not C_Reputation.IsFactionParagonForCurrentPlayer(id) then return end
	local value, threshold = C_Reputation.GetFactionParagonInfo(id)
	return "Paragon " .. Progress(value % threshold, threshold)
end

-- The reputation panel's bar colour: blue for renown, green for friendships, and by standing otherwise.
---@param name string
---@return { r: number, g: number, b: number }?
function ns.FactionColor(name)
	local id = factionIDs[name] or FindFaction(name)
	local data = id and C_Reputation.GetFactionDataByID(id)
	if not id or not data then return end
	if C_Reputation.IsMajorFaction(id) then return BLUE_FONT_COLOR end
	local friendship = C_GossipInfo.GetFriendshipReputation(id)
	if friendship and friendship.friendshipFactionID > 0 then return FACTION_BAR_COLORS[5] end
	return FACTION_BAR_COLORS[data.reaction]
end

-- Standing and progress, such as "Honored 3400/12000".
---@param name string
---@return string?
function ns.ReputationDetail(name)
	local id = factionIDs[name] or FindFaction(name)
	local data = id and C_Reputation.GetFactionDataByID(id)
	if not id or not data then return end

	if C_Reputation.IsMajorFaction(id) then
		local major = C_MajorFactions.GetMajorFactionData(id)
		if not major then return end
		local label = RENOWN_LEVEL_LABEL:format(major.renownLevel)
		if C_MajorFactions.HasMaximumRenown(id) then return Paragon(id) or label end
		return label .. " " .. Progress(major.renownReputationEarned, major.renownLevelThreshold)
	end

	local friendship = C_GossipInfo.GetFriendshipReputation(id)
	if friendship and friendship.friendshipFactionID > 0 then
		local next = friendship.nextThreshold
		if not next then return friendship.reaction end
		return friendship.reaction
			.. " "
			.. Progress(friendship.standing - friendship.reactionThreshold, next - friendship.reactionThreshold)
	end

	local label = GetText("FACTION_STANDING_LABEL" .. data.reaction, UnitSex("player"))
	if data.reaction == MAX_REPUTATION_REACTION then return Paragon(id) or label end
	return label
		.. " "
		.. Progress(
			data.currentStanding - data.currentReactionThreshold,
			data.nextReactionThreshold - data.currentReactionThreshold
		)
end

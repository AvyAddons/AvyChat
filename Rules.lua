---@class AvyChat
local ns = select(2, ...)

local GREY, WHITE, REP_COLOR, HONOR_COLOR = "9d9d9d", "ffffff", "8080ff", "ff4040"

---@param hex string
---@param text string|number
local function Color(hex, text) return ("|cff%s%s|r"):format(hex, text) end

---@param symbol string
---@param body string
local function Line(symbol, body) return Color(GREY, symbol) .. " " .. body end

---@param n string|number
local function Num(n)
	local value = tonumber(n)
	return Color(WHITE, value and BreakUpLargeNumbers(value) or n)
end

-- Stacks show their size, single items show nothing.
---@param n string?
local function Qty(n)
	local value = tonumber(n)
	return value and value > 1 and " " .. Color(WHITE, "x" .. BreakUpLargeNumbers(value)) or ""
end

---@param name string
local function Player(name)
	local _, class = UnitClass(name)
	local color = class and canaccessvalue(class) and RAID_CLASS_COLORS[class]
	name = Ambiguate(name, "short")
	return color and color:WrapTextInColorCode(name) or name
end

---@param color { r: number, g: number, b: number }
---@param text string
local function Paint(color, text) return CreateColor(color.r, color.g, color.b):WrapTextInColorCode(text) end

---@type table<string, number>
local questLevels = {}
---@type table<string, number>
local mobLevels = {}

-- Entries are never removed, so a quest keeps its colour after it leaves the log on turn-in.
function ns.ScanQuests()
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader then questLevels[info.title] = info.difficultyLevel end
	end
end

-- XP lines name the mob but not its level, so levels are remembered by name as units are seen.
---@param unit UnitToken
function ns.CacheUnit(unit)
	if not UnitExists(unit) or UnitIsPlayer(unit) then return end
	local name, level = UnitName(unit), UnitLevel(unit)
	if issecretvalue(name) or issecretvalue(level) then return end
	mobLevels[name] = level
end

---@param title string
local function Quest(title)
	if not questLevels[title] then ns.ScanQuests() end
	local level = questLevels[title]
	return level and Paint(GetQuestDifficultyColor(level), title) or title
end

---@param name string
local function Mob(name)
	local level = mobLevels[name]
	if not level then return name end
	-- Skull mobs report level -1.
	return Paint(level < 0 and QuestDifficultyColors.impossible or GetCreatureDifficultyColor(level), name)
end

local COINS = {
	{ GOLD_AMOUNT, COPPER_PER_GOLD },
	{ SILVER_AMOUNT, COPPER_PER_SILVER },
	{ COPPER_AMOUNT, 1 },
}
for _, coin in ipairs(COINS) do
	coin[1] = coin[1]:gsub("%%d", "(%%d[%%d,.]*)")
end

-- Money lines spell amounts out, such as "1 Gold, 23 Silver".
---@param text string
local function Copper(text)
	local copper = 0
	for _, coin in ipairs(COINS) do
		local amount = text:match(coin[1])
		if amount then copper = copper + tonumber((amount:gsub("%D", ""))) * coin[2] end
	end
	return copper
end

---@param copper number
local function Coins(copper)
	if copper > 0 then return Color(WHITE, C_CurrencyInfo.GetCoinTextureString(copper)) end
end

---@param c string[]
local function SelfItem(c) return Line("+", c[1] .. Qty(c[2])) end

---@param c string[]
local function OtherItem(c) return Line("+", Player(c[1]) .. ": " .. c[2] .. Qty(c[3])) end

---@param c string[]
local function SelfMoney(c)
	local coins = Coins(Copper(c[1]))
	return coins and Line("+", coins)
end

-- The second amount is a bonus on top of the first.
---@param c string[]
local function SelfMoneyBonus(c)
	local coins = Coins(Copper(c[1]) + Copper(c[2]))
	return coins and Line("+", coins)
end

---@param c string[]
local function OtherMoney(c)
	local coins = Coins(Copper(c[2]))
	return coins and Line("+", Player(c[1]) .. ": " .. coins)
end

-- Factions the reputation panel cannot find stay white.
---@param name string
---@param text string?
local function Faction(name, text)
	local color = ns.FactionColor(name)
	return color and Paint(color, text or name) or Color(WHITE, text or name)
end

-- Bonus amounts fold into the gain. Lines without an amount keep only the faction.
---@param symbol string
---@return fun(c: string[]): string
local function Reputation(symbol)
	return function(c)
		local body = Color(REP_COLOR, REPUTATION) .. ": " .. Faction(c[1])
		if c[2] then
			local amount = 0
			for i = 2, #c do
				amount = amount + (tonumber(c[i]) or 0)
			end
			body = Num(math.floor(amount + 0.5)) .. " " .. body
		end
		local detail = ns.db.reputationDetail and ns.ReputationDetail(c[1])
		if detail then body = body .. " (" .. detail .. ")" end
		return Line(symbol, body)
	end
end

---@param standing string
---@param faction string
local function StandingChanged(standing, faction)
	return Line("~", Faction(faction, standing) .. ": " .. Color(WHITE, faction))
end

---@param amount string
---@param source string?
---@param bonus string?
---@param kind string?
local function Experience(amount, source, bonus, kind)
	local body = Num(amount) .. " " .. Color(WHITE, XP)
	if source then body = body .. ": " .. source end
	if bonus and kind then body = body .. " (+" .. Num(bonus) .. " " .. kind:lower() .. ")" end
	return Line("+", body)
end

---@param c string[]
local function KillXP(c) return Experience(c[2], Mob(c[1])) end

---@param c string[]
local function RestedKillXP(c) return Experience(c[2], Mob(c[1]), c[3], c[4]) end

---@param c string[]
local function PlainXP(c) return Experience(c[1]) end

---@param c string[]
local function RestedXP(c) return Experience(c[1], nil, c[2], c[3]) end

---@param index number
---@return fun(c: string[]): string
local function Honor(index)
	return function(c) return Line("+", Num(c[index]) .. " " .. Color(HONOR_COLOR, HONOR)) end
end

---@param c string[]
local function Skill(c) return Line("+", c[1] .. ": " .. Num(c[2])) end

---@class Rule
---@field [1] string GlobalString name
---@field [2] string? setting that enables the rule, nil for always on
---@field [3] fun(c: string[], ...): string?

---@class CompiledRule
---@field pattern string
---@field order number[]
---@field setting string?
---@field format fun(c: string[], ...): string?

-- Rules are tried in order, so a string that is a prefix of another comes after it.
---@type table<string, Rule[]>
local RULES = {
	CHAT_MSG_LOOT = {
		{ "LOOT_ITEM_SELF_MULTIPLE", "loot", SelfItem },
		{ "LOOT_ITEM_SELF", "loot", SelfItem },
		{ "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "loot", SelfItem },
		{ "LOOT_ITEM_PUSHED_SELF", "loot", SelfItem },
		{ "LOOT_ITEM_CREATED_SELF_MULTIPLE", "loot", SelfItem },
		{ "LOOT_ITEM_CREATED_SELF", "loot", SelfItem },
		{ "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE", "loot", SelfItem },
		{ "LOOT_ITEM_BONUS_ROLL_SELF", "loot", SelfItem },
		{ "LOOT_ITEM_REFUND_MULTIPLE", "loot", SelfItem },
		{ "LOOT_ITEM_REFUND", "loot", SelfItem },
		{ "LOOT_ITEM_MULTIPLE", "lootOthers", OtherItem },
		{ "LOOT_ITEM", "lootOthers", OtherItem },
		{ "LOOT_ITEM_PUSHED_MULTIPLE", "lootOthers", OtherItem },
		{ "LOOT_ITEM_PUSHED", "lootOthers", OtherItem },
		{ "LOOT_ITEM_BONUS_ROLL_MULTIPLE", "lootOthers", OtherItem },
		{ "LOOT_ITEM_BONUS_ROLL", "lootOthers", OtherItem },
		{ "LOOT_ITEM_WHILE_PLAYER_INELIGIBLE", "lootOthers", OtherItem },
	},
	CHAT_MSG_MONEY = {
		{ "YOU_LOOT_MONEY_GUILD", nil, SelfMoney },
		{ "YOU_LOOT_MONEY_MOD", nil, SelfMoneyBonus },
		{ "YOU_LOOT_MONEY", nil, SelfMoney },
		{ "LOOT_MONEY_SPLIT_GUILD", nil, SelfMoney },
		{ "LOOT_MONEY_SPLIT_MOD", nil, SelfMoneyBonus },
		{ "LOOT_MONEY_SPLIT", nil, SelfMoney },
		{ "LOOT_MONEY_REFUND", nil, SelfMoney },
		{ "LOOT_MONEY", "lootOthers", OtherMoney },
	},
	CHAT_MSG_CURRENCY = {
		{ "CURRENCY_GAINED_MULTIPLE_OVERFLOW", "currency", SelfItem },
		{ "CURRENCY_GAINED_MULTIPLE_BONUS", "currency", SelfItem },
		{ "CURRENCY_GAINED_MULTIPLE", "currency", SelfItem },
		{ "CURRENCY_GAINED", "currency", SelfItem },
		{ "LOOT_CURRENCY_REFUND", "currency", SelfItem },
	},
	CHAT_MSG_COMBAT_FACTION_CHANGE = {
		{ "FACTION_STANDING_INCREASED_DOUBLE_BONUS", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED_BONUS", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED_ACH_BONUS_ACCOUNT_WIDE", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED_ACH_BONUS", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED_ACCOUNT_WIDE", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED_GENERIC_ACCOUNT_WIDE", "reputation", Reputation("+") },
		{ "FACTION_STANDING_INCREASED_GENERIC", "reputation", Reputation("+") },
		{ "FACTION_STANDING_DECREASED_ACCOUNT_WIDE", "reputation", Reputation("-") },
		{ "FACTION_STANDING_DECREASED", "reputation", Reputation("-") },
		{ "FACTION_STANDING_DECREASED_GENERIC_ACCOUNT_WIDE", "reputation", Reputation("-") },
		{ "FACTION_STANDING_DECREASED_GENERIC", "reputation", Reputation("-") },
	},
	-- EXHAUSTION1 and 2 are rested bonuses. EXHAUSTION4 and 5 are penalties, which are dropped.
	CHAT_MSG_COMBAT_XP_GAIN = {
		{ "COMBATLOG_XPGAIN_EXHAUSTION1_GROUP", "xp", RestedKillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION1_RAID", "xp", RestedKillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION1", "xp", RestedKillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION2_GROUP", "xp", RestedKillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION2_RAID", "xp", RestedKillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION2", "xp", RestedKillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION4_GROUP", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION4_RAID", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION4", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION5_GROUP", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION5_RAID", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_EXHAUSTION5", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_FIRSTPERSON_GROUP", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_FIRSTPERSON_RAID", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_FIRSTPERSON", "xp", KillXP },
		{ "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_GROUP", "xp", PlainXP },
		{ "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_RAID", "xp", PlainXP },
		{ "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED", "xp", PlainXP },
		{ "COMBATLOG_XPGAIN_QUEST", "xp", RestedXP },
	},
	CHAT_MSG_COMBAT_HONOR_GAIN = {
		{ "COMBATLOG_HONORGAIN", "honor", Honor(3) },
		{ "COMBATLOG_HONORGAIN_NO_RANK", "honor", Honor(2) },
		{ "COMBATLOG_HONORAWARD", "honor", Honor(1) },
	},
	CHAT_MSG_SKILL = {
		{ "SKILL_RANK_UP", "skills", Skill },
	},
	CHAT_MSG_SYSTEM = {
		{ "ERR_QUEST_ACCEPTED_S", "quests", function(c) return Line("~", "Accepted: " .. Quest(c[1])) end },
		{ "ERR_QUEST_COMPLETE_S", "quests", function(c) return Line("~", "Completed: " .. Quest(c[1])) end },
		{ "ERR_QUEST_REWARD_MONEY_S", nil, SelfMoney },
		{ "ERR_QUEST_REWARD_EXP_I", "xp", PlainXP },
		{ "ERR_ZONE_EXPLORED_XP", "xp", function(c) return Experience(c[2], c[1]) end },
		{ "ERR_SKILL_UP_SI", "skills", Skill },
		{ "FACTION_STANDING_CHANGED_ACCOUNT_WIDE", "reputation", function(c) return StandingChanged(c[1], c[2]) end },
		{ "FACTION_STANDING_CHANGED", "reputation", function(c) return StandingChanged(c[1], c[2]) end },
		{ "FRIENDSHIP_STANDING_CHANGED_ACCOUNT_WIDE", "reputation", function(c) return StandingChanged(c[2], c[1]) end },
		{ "FRIENDSHIP_STANDING_CHANGED", "reputation", function(c) return StandingChanged(c[2], c[1]) end },
	},
	-- The chat frame formats these lines with the sender's name, so the text still holds a literal "%s".
	CHAT_MSG_ACHIEVEMENT = {
		{ "ACHIEVEMENT_BROADCAST_SELF", "achievements", function(c) return Line("~", "Achieved: " .. c[1]) end },
		{
			"ACHIEVEMENT_BROADCAST",
			"achievements",
			function(c, sender, ...)
				if select(11, ...) == UnitGUID("player") then return Line("~", "Achieved: " .. c[2]) end
				return Line("~", Player(sender) .. ": " .. c[2])
			end,
		},
	},
}

-- Turns a GlobalString into an anchored pattern. Positional arguments such as %2$s
-- capture in text order, and `order` maps each capture back to its argument number.
---@param fmt string
---@return string pattern
---@return number[] order
local function Compile(fmt)
	local order = {}
	local text = fmt:gsub("%%(%d?)%$?(%.?%d?[sdf])", function(position, spec)
		order[#order + 1] = tonumber(position) or #order + 1
		local kind = spec:sub(-1)
		return kind == "s" and "\1" or kind == "d" and "\2" or "\3"
	end)
	text = text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	text = text:gsub("\1", "(.-)"):gsub("\2", "(%%d+)"):gsub("\3", "([%%d%%.,]+)")
	return "^" .. text .. "$", order
end

-- Strings missing from a flavor are skipped.
---@type table<string, CompiledRule[]>
local COMPILED = {}
for event, rules in pairs(RULES) do
	COMPILED[event] = {}
	for _, rule in ipairs(rules) do
		local fmt = _G[rule[1]]
		if type(fmt) == "string" then
			local pattern, order = Compile(fmt)
			tinsert(COMPILED[event], { pattern = pattern, order = order, setting = rule[2], format = rule[3] })
		end
	end
end

-- A line no rule can format keeps its original text.
---@param event string
---@param text string
---@return string?
local function Rewrite(event, text, ...)
	for _, rule in ipairs(COMPILED[event]) do
		local captures = { text:match(rule.pattern) }
		if captures[1] then
			if rule.setting and not ns.db[rule.setting] then return end
			---@type string[]
			local args = {}
			for i, position in ipairs(rule.order) do
				args[position] = captures[i]
			end
			return rule.format(args, ...)
		end
	end
end

---@type number?, string?, string?
local lastID, lastText, lastLine

-- Every chat frame showing a message runs the filter, so the frames after the first reuse its result.
---@param event string
---@param text string
local function Filter(_, event, text, ...)
	local lineID = select(10, ...)
	if lineID ~= lastID or text ~= lastText then
		lastID, lastText, lastLine = lineID, text, Rewrite(event, text, ...)
	end
	if lastLine then return false, lastLine, ... end
end

function ns.RegisterFilters()
	for event in pairs(COMPILED) do
		ChatFrameUtil.AddMessageEventFilter(event, Filter)
	end
end

--!strict
-- Build a Brainrot (Roblox) | ClassEffects.lua
-- Lives in: ReplicatedStorage.Shared
-- Excerpt from the live game, shown as a code sample. Modules it requires are not included in this repo.

-- ClassEffects (Dec 25): what each CLASS really does in a fight, in one place (Waves, Infinite Tower, Center Arena).
-- (Before this a class only changed melee / ranged and the power bonus: a Tank soaked up nothing and a Healer healed nobody.)
--
-- A brainrot has one class (class lock). EVERY classed part makes its job stronger: strength = classed parts / 6. The power jumps for 4 (x1.25) and
-- 6 (x1.75) matching parts (Roles.BonusTiers) come on top. One job and one weakness each. The numbers in Full are for 6 of 6 parts:
--
--   Damage      its own damage (-0.3 = 30% less)
--   Speed       its own attack speed
--   Toughness   how many hits it can take (Waves), its health (arena), its share of the team's health (Tower)
--   Taunt       studs: enemies treat it as this much closer, so they go for it first
--   Heal        health it gives back per second to your most hurt brainrot (share of a normal brainrot's health; it never revives)
--   HealBase    ... and to the base (share of its health per second)
--   Slow        its hits slow the target and everything within PulseRadius, walking AND attacking, for SlowSeconds
--   Push        ... and knock them back this many studs (bosses a quarter)
--   Splash      share of each hit that also lands on every enemy within SplashRadius of the target
--   TeamDamage  every OTHER brainrot of yours deals this much more damage while it stands
--   TeamSpeed   ... and attacks this much faster

local PartTypes = require(script.Parent.PartTypes)

export type Stats = {
	Damage: number,
	Speed: number,
	Toughness: number,
	Taunt: number,
	Heal: number,
	HealBase: number,
	Slow: number,
	Push: number,
	Splash: number,
	TeamDamage: number,
	TeamSpeed: number,
}

local ClassEffects = {}

-- v783 class check (user: a solo Brawler must beat a solo Controller, and out-damage the Wizard; Healer / Support / Controller hit softly). Solo best wave at the
-- same power, average of 7 power levels: Brawler 70, Wizard 64, Tank 61, Controller 56, no class 54, Healer 49, Support 44. Old values in the comments.
ClassEffects.Full = {
	Brawler = { Damage = 1.3, Toughness = 0.1 }, -- (was 0.8, -0.1: it died before its damage counted)
	Tank = { Toughness = 1.1, Taunt = 30, Damage = -0.5 }, -- (was 1, 30, -0.35)
	Healer = { Heal = 0.028, HealBase = 0.004, Damage = -0.6 }, -- (was 0.027, 0.003, -0.25)
	Controller = { Slow = 0.4, Push = 2.5, Damage = -0.5 }, -- (damage was -0.2)
	Wizard = { Splash = 0.6, Speed = -0.1, Toughness = -0.2 }, -- (was 0.9, -0.1, -0.15)
	Support = { TeamDamage = 0.35, TeamSpeed = 0.1, Damage = -0.6 }, -- (was 0.25, 0.08, -0.35)
} :: { [string]: { [string]: number } }

ClassEffects.HealEvery = 3 -- seconds between two heals of a Healer (each gives HealEvery x Heal)
ClassEffects.SlowSeconds = 2
ClassEffects.PulseRadius = 8 -- studs around the target that a Controller's hit slows and pushes
ClassEffects.SplashOnOne = 0.5 -- in the Tower there is only one boss: this share of the blast lands on it as extra damage
ClassEffects.SplashRadius = 16 -- studs around the target that a Wizard's blast reaches

local FIELDS = { "Damage", "Speed", "Toughness", "Taunt", "Heal", "HealBase", "Slow", "Push", "Splash", "TeamDamage", "TeamSpeed" }

-- (Dec 30, user) the colour of a ranged brainrot's shot, themed on its class: Healer green, Wizard blue, Controller purple, Support gold.
-- `stats` = the brainrot's class stats (ClassEffects.For): the class is read from what it does. nil = no class colour (the default shot colour is used).
ClassEffects.BeamColors = {
	Healer = Color3.fromRGB(110, 255, 150),
	Wizard = Color3.fromRGB(90, 170, 255),
	Controller = Color3.fromRGB(190, 130, 255),
	Support = Color3.fromRGB(255, 215, 80),
}
function ClassEffects.BeamColor(stats: any): Color3?
	if type(stats) ~= "table" then
		return nil
	end
	if (stats.Heal or 0) > 0 then
		return ClassEffects.BeamColors.Healer
	elseif (stats.Splash or 0) > 0 then
		return ClassEffects.BeamColors.Wizard
	elseif (stats.Slow or 0) > 0 then
		return ClassEffects.BeamColors.Controller
	elseif (stats.TeamDamage or 0) > 0 then
		return ClassEffects.BeamColors.Support
	end
	return nil
end

-- The stats of a brainrot with `parts` classed parts (0 = no class: everything 0).
function ClassEffects.For(role: string?, parts: number): Stats
	local full = if role then ClassEffects.Full[role] else nil
	local strength = math.clamp(parts, 0, 6) / 6
	local stats: any = {}
	for _, field in FIELDS do
		stats[field] = if full and full[field] then full[field] * strength else 0
	end
	return stats
end

-- The same from a brainrot's parts ({ [slot] = part }): stats, class, classed parts.
function ClassEffects.ForParts(parts: { [string]: any }): (Stats, string?, number)
	local counts: { [string]: number } = {}
	for _, slot in PartTypes.Slots do
		local part = parts[slot]
		if part and part.Role then
			counts[part.Role] = (counts[part.Role] or 0) + 1
		end
	end
	local best: string?, bestCount = nil, 0
	for role, count in counts do
		if count > bestCount then
			best, bestCount = role, count
		end
	end
	return ClassEffects.For(best, bestCount), best, bestCount
end

-- What a class does and what it costs, as text for the screens (always the real numbers, for 6 of 6 parts).
function ClassEffects.Describe(role: string): (string, string)
	local full = ClassEffects.Full[role]
	if not full then
		return "", ""
	end
	local function pct(value: number?): string
		return string.format("%d%%", math.floor(math.abs(value or 0) * 100 + 0.5))
	end
	local job = ""
	if role == "Brawler" then
		job = "+" .. pct(full.Damage) .. " damage and takes " .. pct(full.Toughness) .. " more hits."
	elseif role == "Tank" then
		job = string.format("Takes %gx the hits, and enemies attack it first.", 1 + full.Toughness)
	elseif role == "Healer" then
		job = string.format("Heals your most hurt brainrot and your base every %gs.", ClassEffects.HealEvery)
	elseif role == "Controller" then
		job = "Slows enemies by " .. pct(full.Slow) .. " and knocks them back."
	elseif role == "Wizard" then
		job = "Blasts every enemy around its target for " .. pct(full.Splash) .. " damage."
	elseif role == "Support" then
		job = "Your other brainrots: +" .. pct(full.TeamDamage) .. " damage, +" .. pct(full.TeamSpeed) .. " attack speed."
	end
	local costs = {}
	if role == "Brawler" then
		table.insert(costs, "has to fight up close")
	end
	if (full.Damage or 0) < 0 then
		table.insert(costs, "-" .. pct(full.Damage) .. (if role == "Support" then " own damage" else " damage"))
	end
	if (full.Speed or 0) < 0 then
		table.insert(costs, pct(full.Speed) .. " slower")
	end
	if (full.Toughness or 0) < 0 then
		table.insert(costs, "takes " .. pct(full.Toughness) .. " fewer hits")
	end
	return job, table.concat(costs, ", ")
end

return ClassEffects


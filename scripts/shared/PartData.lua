--!strict
-- Build a Brainrot (Roblox) | PartData.lua
-- Lives in: ReplicatedStorage.Shared
-- Excerpt from the live game, shown as a code sample. Modules it requires are not included in this repo.

-- PartData: the record of ONE part a player owns, plus a validator.
-- Parts are plain data tables (cheap to store and save). The 3D model is looked up separately
-- through PartRegistry and cloned only when a brainrot is assembled or previewed.
--
-- A freshly rolled part has NO role. The first role assignment happens at the Blacksmith.
-- How rare a part is lives in its Odds ("1 in N"), see Rarities.

local HttpService = game:GetService("HttpService")

local Augments = require(script.Parent.Augments)
local Brainrots = require(script.Parent.Brainrots)
local PartTypes = require(script.Parent.PartTypes)
local Roles = require(script.Parent.Roles)
local WorldsConfig = require(script.Parent.WorldsConfig)

export type Part = {
	Id: string, -- unique id of this exact part
	BrainrotId: string,
	PartType: PartTypes.PartType,
	Odds: number, -- 1 in N (bigger = rarer). Limited parts use Rarities.LimitedOdds.
	Limited: boolean?, -- true = a Limited part (never rolled, merged or sold)
	Level: number,
	Role: Roles.Role?,
	Augment: Augments.Augment?,
	Favorite: boolean?, -- true = protected from being sold or merged
	Acquired: number?, -- when it was obtained (milliseconds since 1970), used by the "New" sort
	World: string?, -- the world it dropped in (nil = Woods, for parts saved before worlds existed)
}

export type NewPartParams = {
	BrainrotId: string,
	PartType: PartTypes.PartType,
	Odds: number,
	Limited: boolean?,
	Level: number?,
	Role: Roles.Role?,
	Augment: Augments.Augment?,
	Id: string?,
	World: string?,
}

local PartData = {}

-- PLACEHOLDER: blacksmith upgrades run 20-40 levels.
PartData.MaxLevel = 40

-- Returns (true) or (false, reason).
function PartData.Validate(part: any): (boolean, string?)
	if type(part) ~= "table" then
		return false, "part must be a table"
	end
	if type(part.Id) ~= "string" or part.Id == "" then
		return false, "Id must be a non-empty string"
	end
	if not Brainrots.IsValid(part.BrainrotId) then
		return false, "unknown BrainrotId: " .. tostring(part.BrainrotId)
	end
	if not PartTypes.IsValid(part.PartType) then
		return false, "unknown PartType: " .. tostring(part.PartType)
	end
	if type(part.Odds) ~= "number" or part.Odds ~= part.Odds or part.Odds % 1 ~= 0 or part.Odds < 1 or part.Odds > 1e15 then
		return false, "Odds must be a whole number from 1 to 1e15, got " .. tostring(part.Odds)
	end
	if part.Limited ~= nil and type(part.Limited) ~= "boolean" then
		return false, "Limited must be true or false"
	end
	if type(part.Level) ~= "number" or part.Level % 1 ~= 0 or part.Level < 1 or part.Level > PartData.MaxLevel then
		return false, "Level must be a whole number from 1 to " .. PartData.MaxLevel
	end
	if part.Role ~= nil and not Roles.IsValid(part.Role) then
		return false, "unknown Role: " .. tostring(part.Role)
	end
	if part.Augment ~= nil and not Augments.IsValid(part.Augment) then
		return false, "unknown Augment: " .. tostring(part.Augment)
	end
	if part.Favorite ~= nil and type(part.Favorite) ~= "boolean" then
		return false, "Favorite must be true or false"
	end
	if part.World ~= nil and not WorldsConfig.IsWorld(part.World) then
		return false, "unknown World: " .. tostring(part.World)
	end
	if part.Acquired ~= nil and type(part.Acquired) ~= "number" then
		return false, "Acquired must be a number"
	end
	return true, nil
end

-- Creates a validated part. Errors if the data is invalid.
function PartData.new(params: NewPartParams): Part
	local part = {
		Id = params.Id or HttpService:GenerateGUID(false),
		BrainrotId = params.BrainrotId,
		PartType = params.PartType,
		Odds = params.Odds,
		Limited = params.Limited,
		Level = params.Level or 1,
		Role = params.Role,
		Augment = params.Augment,
		Acquired = DateTime.now().UnixTimestampMillis,
		World = params.World,
	}
	local ok, reason = PartData.Validate(part)
	if not ok then
		error("PartData.new: " .. tostring(reason), 2)
	end
	return part :: Part
end

return PartData


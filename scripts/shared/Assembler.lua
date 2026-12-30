--!strict
-- Build a Brainrot (Roblox) | Assembler.lua
-- Lives in: ReplicatedStorage.Shared
-- Excerpt from the live game, shown as a code sample. Modules it requires are not included in this repo.

-- Assembler: builds a real 3D brainrot from 6 parts by cloning each part's template model and
-- snapping it onto the Torso at the joint attachments (see the model convention in PartTypes).
--
-- Because every joint position is defined by the TORSO, parts from different brainrots always
-- connect, whatever their proportions.
--
-- Usage:
--   local model, reason = Assembler.Build(loadout, { Parent = workspace, CFrame = CFrame.new(0, 5, 0) })
--   loadout = { Head = part, Torso = part, LeftArm = part, RightArm = part, LeftLeg = part, RightLeg = part }
--   (each value is a PartData.Part; its PartType must match the slot)

-- ON THE SERVER only the torso is anchored; the other parts hang on it with welds. Moving the model then sends ONE position to the players instead of one per part
-- (they used to be anchored one by one: 6-86 positions per brainrot per step, the biggest source of lag with several players). The clients detach the parts on
-- their side and animate them (StarterPlayerScripts.BrainrotWalk) and put on the variant decoration (BrainrotDress).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local PartData = require(script.Parent.PartData)
local PartRegistry = require(script.Parent.PartRegistry)
local PartTypes = require(script.Parent.PartTypes)

export type BuildOptions = {
	Name: string?, -- name of the built Model (default "Brainrot")
	Parent: Instance?, -- where to put it (default: workspace)
	CFrame: CFrame?, -- where the torso goes (default: the origin)
	Anchored: boolean?, -- default true (display). Pass false to let physics/combat move it.
	AllowPartial: boolean?, -- true = build with whatever parts are equipped (the Torso is always required)
	NameTag: boolean?, -- true = your own brainrot: the clients put the name + power tag over it (StarterPlayerScripts.BrainrotNameTags)
	Spawned: boolean?, -- true = a brand-new brainrot appearing in the world: stamped with SpawnAt before it is parented, so BrainrotWalk can climb it out of the floor
}

local Assembler = {}
local SERVER = RunService:IsServer()

-- Returns (true) or (false, reason). Checks the slots are filled with valid parts of the right
-- type that have 3D templates. By default all 6 slots are required; with allowPartial, only the
-- Torso is required (it defines every joint) and empty slots are skipped.
function Assembler.ValidateLoadout(loadout: any, allowPartial: boolean?): (boolean, string?)
	if type(loadout) ~= "table" then
		return false, "loadout must be a table"
	end
	for _, slot in PartTypes.Slots do
		local part = loadout[slot]
		if part == nil then
			if allowPartial and slot ~= "Torso" then
				continue
			end
			return false, "missing part for slot " .. slot
		end
		local ok, reason = PartData.Validate(part)
		if not ok then
			return false, slot .. ": " .. tostring(reason)
		end
		local needed = PartTypes.SlotToPartType[slot]
		if part.PartType ~= needed then
			return false, slot .. " needs a " .. needed .. " part but got a " .. part.PartType
		end
		if not PartRegistry.GetTemplate(part.BrainrotId, part.PartType, part.World) then
			return false, slot .. ": no 3D template for " .. part.BrainrotId .. "." .. part.PartType
		end
	end
	return true, nil
end

local function clonePart(part: PartData.Part, slot: string): Model
	local template, undressed = nil, nil
	if SERVER then
		template, undressed = PartRegistry.GetBareTemplate(part.BrainrotId, part.PartType, part.World)
	else
		template = PartRegistry.GetTemplate(part.BrainrotId, part.PartType, part.World)
	end
	assert(template, "missing template") -- already checked by ValidateLoadout
	local clone = template:Clone()
	clone.Name = slot
	if undressed then
		clone:SetAttribute("Dress", undressed) -- the clients add this world's decoration
		CollectionService:AddTag(clone, "BrainrotDress")
	end
	-- Stamp the part's data onto the model so later systems (roles, combat, UI) can read it.
	clone:SetAttribute("PartId", part.Id)
	clone:SetAttribute("BrainrotId", part.BrainrotId)
	clone:SetAttribute("PartType", part.PartType)
	clone:SetAttribute("Odds", part.Odds)
	clone:SetAttribute("Level", part.Level)
	if part.Role then
		clone:SetAttribute("Role", part.Role)
	end
	if part.Augment then
		clone:SetAttribute("Augment", part.Augment)
	end
	return clone
end

local function getAttachment(model: Model, name: string): Attachment
	local found = model:FindFirstChild(name, true)
	assert(found and found:IsA("Attachment"), model.Name .. " is missing attachment " .. name)
	return found :: Attachment
end

-- Moves the model so its PrimaryPart sits at the given CFrame.
local function setPrimaryCFrame(model: Model, cframe: CFrame)
	local primary = model.PrimaryPart :: BasePart
	local pivotOffset = primary.CFrame:ToObjectSpace(model:GetPivot())
	model:PivotTo(cframe * pivotOffset)
end

local function weld(part0: BasePart, part1: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part0
end

function Assembler.Build(loadout: any, options: BuildOptions?): (Model?, string?)
	local opts: BuildOptions = options or {}
	local ok, reason = Assembler.ValidateLoadout(loadout, opts.AllowPartial)
	if not ok then
		return nil, reason
	end

	local anchored = true
	if opts.Anchored == false then
		anchored = false
	end

	local model = Instance.new("Model")
	model.Name = opts.Name or "Brainrot"

	-- 1. Torso goes down first; every other part is positioned from its joints.
	local torsoModel = clonePart(loadout.Torso, "Torso")
	torsoModel.Parent = model
	setPrimaryCFrame(torsoModel, opts.CFrame or CFrame.new())
	local torsoPrimary = torsoModel.PrimaryPart :: BasePart

	local slotModels: { Model } = { torsoModel }

	-- 2. Snap each other part onto its torso joint.
	for _, slot in PartTypes.Slots do
		if slot ~= "Torso" and loadout[slot] ~= nil then
			local joint = PartTypes.SlotJoints[slot]
			local partModel = clonePart(loadout[slot], slot)
			partModel.Parent = model

			local target = getAttachment(torsoModel, joint.TorsoAttachment).WorldCFrame
			local primary = partModel.PrimaryPart :: BasePart
			local attachment = getAttachment(partModel, joint.PartAttachment)
			local attachmentInPrimary = primary.CFrame:ToObjectSpace(attachment.WorldCFrame)

			-- Right-side parts reuse the same model, turned 180 degrees around the joint.
			local flip = CFrame.identity -- both sides face the same way (a turned right arm/leg pointed its details backwards)

			setPrimaryCFrame(partModel, target * flip * attachmentInPrimary:Inverse())
			table.insert(slotModels, partModel)
		end
	end

	model.PrimaryPart = torsoPrimary
	if SERVER and anchored then
		model:SetAttribute("Rigged", true) -- (its parts hang on the torso: Glide.Place moves only that)
	end
	if opts.Spawned then
		model:SetAttribute("SpawnAt", workspace:GetServerTimeNow())
	end
	model.Parent = opts.Parent or workspace
	if opts.NameTag then
		CollectionService:AddTag(model, "BrainrotNameTag")
	end

	-- 3. Weld everything together (after parenting, so the welds keep the positions above).
	for _, slotModel in slotModels do
		local primary = slotModel.PrimaryPart :: BasePart
		for _, descendant in slotModel:GetDescendants() do
			if descendant:IsA("BasePart") and descendant ~= primary then
				weld(primary, descendant)
			end
		end
		if slotModel ~= torsoModel then
			weld(torsoPrimary, primary)
		end
	end

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			if SERVER and anchored and descendant ~= torsoPrimary then
				descendant.Massless = true
				descendant.Anchored = false -- (hangs on the anchored torso)
			else
				descendant.Anchored = anchored
			end
		end
	end

	return model, nil
end

-- Colours a built brainrot (enemies reddish, gold ones golden, bosses purple). The clients give the decoration they add the same tint.
function Assembler.Tint(model: Model, color: Color3, amount: number)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Color = descendant.Color:Lerp(color, amount)
		end
	end
	model:SetAttribute("TintColor", color)
	model:SetAttribute("TintAmount", amount)
end

return Assembler


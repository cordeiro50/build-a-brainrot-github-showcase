--!strict
-- Build a Brainrot (Roblox) | BrainrotNameTags (LocalScript)
-- Lives in: StarterPlayerScripts
-- Excerpt from the live game, shown as a code sample. Modules it requires are not included in this repo.

-- BrainrotNameTags (client): a small tag over every brainrot you (and other players) built: a NAME on top and its POWER under it.
--   * Name = FIRST name from the HEAD's brainrot + LAST name from the TORSO's brainrot ("Tung" + "Sahur" = Tung Sahur).
--     Head and torso from the same brainrot = that brainrot's full name.
--   * Power = Power.BrainrotPower of its parts, in a colour that changes with the size of the number (grey -> green -> blue -> purple -> pink -> red -> orange -> gold -> white).
-- Which models get a tag is decided by the server: Assembler.Build(..., { NameTag = true }) adds the CollectionService tag "BrainrotNameTag" (enemies do not get one).
-- Cheap: one BillboardGui with two labels per brainrot, built once; NameRange scales its distance with the player's name-distance setting.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Power = require(Shared:WaitForChild("Power"))
local PartTypes = require(Shared:WaitForChild("PartTypes"))

local TAG = "BrainrotNameTag"
local MAX_DISTANCE = 110

-- power -> colour (every 10x is the next colour; smooth in between)
local STOPS: { Color3 } = {
	Color3.fromRGB(205, 208, 220), -- < 100
	Color3.fromRGB(110, 230, 120), -- 100
	Color3.fromRGB(80, 220, 235), -- 1K
	Color3.fromRGB(90, 150, 255), -- 10K
	Color3.fromRGB(180, 110, 255), -- 100K
	Color3.fromRGB(255, 100, 210), -- 1M
	Color3.fromRGB(255, 80, 80), -- 10M
	Color3.fromRGB(255, 150, 50), -- 100M
	Color3.fromRGB(255, 215, 60), -- 1B
	Color3.fromRGB(255, 250, 200), -- 10B and more
}
-- power needed for each colour (a fully maxed brainrot is roughly 200K; the top tier is an animated rainbow)
local THRESHOLDS = { 0, 100, 500, 2000, 10000, 30000, 70000, 120000, 200000 }
local RAINBOW_AT = 300000
local rainbowLabels: { TextLabel } = {}
RunService.RenderStepped:Connect(function()
	local color = Color3.fromHSV((os.clock() * 0.35) % 1, 0.75, 1)
	for index = #rainbowLabels, 1, -1 do
		local textLabel = rainbowLabels[index] :: TextLabel
		if textLabel.Parent then
			textLabel.TextColor3 = color
		else
			table.remove(rainbowLabels, index)
		end
	end
end)
local function powerColor(power: number): Color3
	if power <= 100 then
		return STOPS[1]
	end
	for index = #THRESHOLDS, 1, -1 do
		if power >= THRESHOLDS[index] then
			local nextThreshold = THRESHOLDS[index + 1]
			if not nextThreshold then
				return STOPS[#STOPS - 1] -- gold
			end
			local alpha = math.log(power / math.max(1, THRESHOLDS[index])) / math.log(nextThreshold / math.max(1, THRESHOLDS[index]))
			return (STOPS[index] :: Color3):Lerp(STOPS[index + 1] :: Color3, math.clamp(alpha, 0, 1))
		end
	end
	return STOPS[1]
end

local function short(n: number): string
	if n < 10000 then
		return tostring(math.floor(n + 0.5))
	end
	for _, unit in { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } :: { { any } } do
		if n >= unit[1] then
			local value = n / unit[1]
			return string.format(if value >= 100 then "%.0f" elseif value >= 10 then "%.1f" else "%.2f", value) .. unit[2]
		end
	end
	return tostring(math.floor(n))
end

local function wordsOf(name: string): { string }
	local words = {}
	for word in string.gmatch(name, "%S+") do
		table.insert(words, word)
	end
	return words
end

local function displayName(brainrotId: any): string
	local info = Brainrots.Info[brainrotId]
	return if info then info.DisplayName else tostring(brainrotId)
end

-- first name from the head, last name from the torso
local function fullName(headId: any, torsoId: any): string
	if torsoId == nil then
		return displayName(headId)
	end
	if headId == nil or headId == torsoId then
		return displayName(torsoId)
	end
	local first = wordsOf(displayName(headId))[1] or displayName(headId)
	local lastWords = wordsOf(displayName(torsoId))
	local last = lastWords[#lastWords] or displayName(torsoId)
	if first == last then
		return first
	end
	return first .. " " .. last
end

local function slotParts(model: Model): { [string]: any }
	local parts: { [string]: any } = {}
	for _, slot in PartTypes.Slots do
		local slotModel = model:FindFirstChild(slot)
		if slotModel then
			parts[slot] = {
				PartType = slotModel:GetAttribute("PartType"),
				BrainrotId = slotModel:GetAttribute("BrainrotId"),
				Odds = slotModel:GetAttribute("Odds"),
				Level = slotModel:GetAttribute("Level"),
				Role = slotModel:GetAttribute("Role"),
				Augment = slotModel:GetAttribute("Augment"),
			}
		end
	end
	return parts
end

local function label(parent: Instance, name: string, size: UDim2, position: UDim2, textSize: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Size = size
	text.Position = position
	text.Font = Enum.Font.FredokaOne -- the same font and outline as the player name tags (UI.NameTags)
	text.TextSize = textSize
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeColor3 = Color3.new(0, 0, 0)
	text.TextStrokeTransparency = 0.25
	text.Parent = parent
	return text
end

-- STEADY ANCHOR: the body bobs/rolls every frame (BrainrotWalk), which made tags shake. The tag and the health bar hang on an invisible
-- client part that follows the body smoothly (fast sideways, slow up/down), so the bob is filtered out.
local anchors: { { Part: Part, Root: BasePart } } = {}
RunService.RenderStepped:Connect(function(dt)
	local sideways = 1 - math.exp(-16 * dt)
	local vertical = 1 - math.exp(-2.2 * dt)
	for index = #anchors, 1, -1 do
		local entry = anchors[index] :: any
		if not entry.Root.Parent or not entry.Part.Parent then
			entry.Part:Destroy()
			table.remove(anchors, index)
		else
			local now = entry.Part.Position
			local target = entry.Root.Position
			entry.Part.Position = Vector3.new(
				now.X + (target.X - now.X) * sideways,
				now.Y + (target.Y - now.Y) * vertical,
				now.Z + (target.Z - now.Z) * sideways
			)
		end
	end
end)

local anchorOf: { [Instance]: Part } = {}
local function makeAnchor(root: BasePart): Part
	local existing = anchorOf[root]
	if existing and existing.Parent then
		return existing
	end
	local part = Instance.new("Part")
	part.Name = "NameTagAnchor"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Position = root.Position
	part.Parent = workspace.CurrentCamera
	table.insert(anchors, { Part = part, Root = root })
	anchorOf[root] = part
	return part
end

-- health bars of models WITHOUT a name tag (enemies, bosses) also hang on the steady anchor so they do not shake
local function steadyBar(gui: Instance)
	if not gui:IsA("BillboardGui") or gui.Name == "NameTagGui" then
		return
	end
	local root = gui.Parent
	if not root or not root:IsA("BasePart") then
		return
	end
	local model = root:FindFirstAncestorOfClass("Model")
	if not model or model.PrimaryPart ~= root or root:IsDescendantOf(game:GetService("Players")) then
		return
	end
	task.defer(function()
		local back = gui:FindFirstChildWhichIsA("Frame")
		if gui.Parent == root and back and back:FindFirstChildWhichIsA("Frame") and not gui:GetAttribute("Steady") then
			gui:SetAttribute("Steady", true)
			gui.Adornee = makeAnchor(root)
		end
	end)
end
workspace.DescendantAdded:Connect(steadyBar)
for _, descendant in workspace:GetDescendants() do
	steadyBar(descendant)
end

local function build(model: Model)
	local root = model.PrimaryPart
	if not root or root:FindFirstChild("NameTagGui") then
		return
	end
	local parts = slotParts(model)
	if not parts.Torso then
		return
	end
	local name = fullName(if parts.Head then parts.Head.BrainrotId else nil, parts.Torso.BrainrotId)
	local ok, power = pcall(Power.BrainrotPower, parts)
	local powerValue = if ok then power else 0

	-- float just above the highest part (parts may be scaled), measured once the model has settled
	local top = 6
	local okBox, cf, size = pcall(function()
		local c, s = model:GetBoundingBox()
		return c, s
	end)
	if okBox then
		top = math.max(3, (cf :: CFrame).Position.Y + (size :: Vector3).Y / 2 - root.Position.Y) + 1.4
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTagGui"
	local anchor = makeAnchor(root)
	gui.Adornee = anchor
	gui.Size = UDim2.fromOffset(220, 46)
	gui.StudsOffsetWorldSpace = Vector3.new(0, top, 0)
	gui.SizeOffset = Vector2.new(0, 0.5) -- the tag's BOTTOM edge (the power number) sits at the anchor point, so a big head can never hide it, at any distance
	gui.AlwaysOnTop = false
	gui.MaxDistance = MAX_DISTANCE
	gui.LightInfluence = 0
	gui.Parent = root

	local nameLabel = label(gui, "Name", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 0), 20)
	nameLabel.Text = name
	nameLabel.TextScaled = false

	-- HEALTH BAR ABOVE THE NAME: the server's bar (a BillboardGui in the same part) is moved to the tag's spot and lifted by its own height with SizeOffset,
	-- so it always sits right on top of the name, whatever size the brainrot is.
	local function liftBar(child: Instance)
		if child:IsA("BillboardGui") and child ~= gui then
			local height = math.max(6, child.Size.Y.Offset)
			child:SetAttribute("Steady", true)
			child.Adornee = anchor
			child.StudsOffsetWorldSpace = Vector3.new(0, top, 0)
			child.SizeOffset = Vector2.new(0, (46 + height / 2 + 3) / height) -- (tag is 46px tall and now sits fully above the anchor point)
		end
	end
	for _, child in root:GetChildren() do
		liftBar(child)
	end
	root.ChildAdded:Connect(liftBar)

	local powerLabel = label(gui, "Power", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 25), 16)
	powerLabel.Text = short(powerValue)
	powerLabel.TextColor3 = powerColor(powerValue)
	if powerValue >= RAINBOW_AT then
		table.insert(rainbowLabels, powerLabel)
	end
end

local function track(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.spawn(function()
		-- wait for the model's parts to arrive (a streamed-in model may not have its torso yet)
		local waited = 0
		while model.Parent and (not model.PrimaryPart or not model:FindFirstChild("Torso")) and waited < 5 do
			task.wait(0.2)
			waited += 0.2
		end
		if model.Parent then
			task.wait(0.3)
			build(model)
		end
	end)
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(track)
for _, model in CollectionService:GetTagged(TAG) do
	track(model)
end


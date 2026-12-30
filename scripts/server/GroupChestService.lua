--!strict
-- Build a Brainrot (Roblox) | GroupChestService.lua (server ModuleScript)
-- Lives in: ServerStorage.Modules
-- Excerpt from the live game, shown as a code sample. Modules it requires are not included in this repo.

-- GroupChestService: the Group Chest circle. SERVER ONLY.
-- One remote, GroupChestRequest(action):
--   "Get"      -> { Success, Granted, GroupName, Gems, Coins }
--   "Prompted" -> the client says it showed the join pop-up and the player agreed (only changes the message below)
--   "Verify"   -> checks the player's group membership LIVE (GroupService:GetGroupsAsync, not the cached IsInGroup)
--                 Code "granted"        = in the group: the one-time reward was just paid
--                 Code "already"        = in the group, the reward was paid before
--                 Code "not_in_group"   = not in the group
--                 Code "rejoin"         = the player just joined (pop-up) but Roblox doesn't show it yet: rejoin the game
-- The player must stand in their own Group Chest circle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GroupService = game:GetService("GroupService")

local GroupChestConfig = require(ReplicatedStorage.Shared.GroupChestConfig)
local DataService = require(script.Parent.DataService)
local StationService = require(script.Parent.StationService)
local ShopConfig = require(ReplicatedStorage.Shared.ShopConfig)
local PartRewards = require(script.Parent.PartRewards)
local Roller = require(script.Parent.Roller)
local PartWon = require(script.Parent.PartWon)

local GroupChestService = {}

local started = false

-- Live membership: the player's groups from Roblox right now. nil = the lookup failed.
local function isMember(player: Player): boolean?
	local groupId = GroupChestConfig.GroupId()
	if groupId == 0 then
		return nil
	end
	local ok, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if not ok or type(groups) ~= "table" then
		return nil
	end
	for _, group in groups do
		if group.Id == groupId then
			return true
		end
	end
	return false
end

function GroupChestService.Handle(player: Player, profile: any, action: any): any
	local granted = profile.Unlocks[GroupChestConfig.UnlockKey] == true
	local info = { GroupName = GroupChestConfig.GroupName, Gems = GroupChestConfig.Gems, Coins = GroupChestConfig.Coins, GroupId = GroupChestConfig.GroupId() }
	if action == "Get" then
		info.Success = true
		info.Granted = granted
		return info
	end
	if not StationService.IsInside(player, "GroupChest") then
		return { Success = false, Code = "refused", Reason = "Stand in the Group Chest circle first." }
	end
	if action == "Prompted" then
		player:SetAttribute("GroupJoinPrompted", true)
		return { Success = true }
	end
	if action ~= "Verify" then
		return { Success = false, Code = "bad_request", Reason = "Unknown action." }
	end

	local member = isMember(player)
	if member == nil then
		return { Success = false, Code = "unavailable", Reason = "Couldn't check the group right now. Try again in a moment." }
	end
	if not member then
		if player:GetAttribute("GroupJoinPrompted") == true then
			return { Success = true, Code = "rejoin", Granted = granted, Reason = "Not detected yet. Rejoin the game, then press Verify again." }
		end
		return { Success = true, Code = "not_in_group", Granted = granted, Reason = "You are not in the group yet." }
	end
	-- (Dec 28 anti-dupe: the group lookup above WAITS, so the flag is read again here, after it: a second Verify that ran in parallel must not pay again)
	if granted or profile.Unlocks[GroupChestConfig.UnlockKey] == true then
		return { Success = true, Code = "already", Granted = true, Reason = "You are in the group. The reward was already paid." }
	end
	profile.Unlocks[GroupChestConfig.UnlockKey] = true
	profile.Gems += GroupChestConfig.Gems
	profile.Currency += GroupChestConfig.Coins -- a gift: the Coin Earnings upgrade does not multiply it
	-- (Dec 30, user) + ONE LUCKY PART CRATE: one random part (Head / Torso / Arm / Leg) at the Lucky Part Crate's luck (ShopConfig.LuckyCrateLuck x the player's luck),
	-- kept even with auto-delete on, shown as the usual "YOU WON!" card. Bag full = the reward's Rot Gems again, so the one-time gift is never lost.
	local gotPart = false
	local okRoll, rolled = pcall(function()
		local types = { "Head", "Torso", "Arm", "Leg" }
		local rng = Random.new()
		local part = Roller.RollPart(types[rng:NextInteger(1, #types)] :: any, { Random = rng, Luck = require(script.Parent.ProgressPay).Luck(profile) * ShopConfig.LuckyCrateLuck, OwnedWorlds = profile.Worlds.Owned })
		local given = PartRewards.Give(profile, part, "Gift")
		if given.Kept then
			PartWon.Notify(player, { { Part = part, New = given.NewEntry == true } }, "Group")
			return true
		end
		return false
	end)
	gotPart = okRoll and rolled == true
	profile.Rerolls = (profile.Rerolls or 0) + 1 -- (Dec 30, user) + ONE AUGMENT REROLL, same counter as the Bonus Spin's Reroll prize
	if not gotPart then
		profile.Gems += GroupChestConfig.Gems
	end
	return { Success = true, Code = "granted", Granted = true, Gems = GroupChestConfig.Gems + (if gotPart then 0 else GroupChestConfig.Gems), Coins = GroupChestConfig.Coins, LuckyPart = gotPart, Reroll = 1, Reason = "You are in the group. Reward granted!" }
end

function GroupChestService.Start()
	if started then
		return
	end
	started = true
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	local request = Instance.new("RemoteFunction")
	request.Name = "GroupChestRequest"
	request.Parent = remotes
	request.OnServerInvoke = require(script.Parent.RemoteGuard).Wrap(request, function(player: Player, action: any)
		local profile = DataService.GetProfile(player)
		if not profile then
			return { Success = false, Code = "no_data", Reason = "Your data hasn't loaded yet." }
		end
		return GroupChestService.Handle(player, profile, action)
	end)
end

return GroupChestService


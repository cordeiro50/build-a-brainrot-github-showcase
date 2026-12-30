--!strict
-- Build a Brainrot (Roblox) | RollConfig.lua
-- Lives in: ReplicatedStorage.Shared
-- Excerpt from the live game, shown as a code sample. Modules it requires are not included in this repo.

-- RollConfig: tuning values for rolling parts. Shared so the client can show odds (the "?" popup).
-- All numbers are PLACEHOLDERS to be tuned in playtesting.
--
-- The odds themselves live in Rarities (Rarities.Steps and Rarities.RollOdds).

local RollConfig = {}

-- Chance (0 to 1) that a freshly rolled part carries an augment.
RollConfig.AugmentChance = require(script.Parent.Augments).TotalChance() -- the sum of every augment's own chance (see Augments.Odds)

-- Luck multiplies the chance of EVERY rarity step (2x luck = twice the chance of each odds, see Rarities.RollOdds).
-- 1 = normal odds.
-- Golden rolls and luck boosts work by passing a higher Luck into the roller.
RollConfig.DefaultLuck = 1

-- GOLDEN ROLL (Dec 13, reworked Dec 24): every GoldenEvery-th roll is a Golden Roll by itself (the roll button shows n/10). It has GoldenCycleLuck x luck (plus the Golden Luck skill nodes), nothing else.
-- A Golden Roll ITEM works the same. The LUCKY Roll item is the stronger, rarer one: ItemConfig.LuckyRollLuck x luck AND every reel keeps the best of 3.
-- The counter lives in profile.Stats.RollCycle = the number of the NEXT roll (1..GoldenEvery). PLACEHOLDER numbers for the balance pass.
RollConfig.GoldenEvery = 10
RollConfig.GoldenCycleLuck = 5 -- Dec 24: the free Golden Roll is plain 5x luck (no best-of-3); the Lucky Roll ITEM is the strong one (ItemConfig.LuckyRollLuck = 8x + best of 3)

-- UNLOCKED PARTS DROP A BIT MORE OFTEN (Dec 24): once a part is in your Index, the chance to roll THAT part again is multiplied, so very rare parts can be
-- collected in numbers and merged. Only the real chance changes: the part keeps its printed odds ("1 in 1,000,000"), name, look and merge value.
-- Parts rarer than UnlockedBoostFromOdds get a boost that grows with rarity: 1 + log10(odds / UnlockedBoostFromOdds), capped at UnlockedBoostMax.
-- (1 in 1,000 = x1, 1 in 10,000 = x2, 1 in 100,000 = x3, 1 in 1,000,000 = x4 -> it behaves like 1 in 250,000, 1 in 1B = x7.) Commons never change, so new parts stay as easy to find. PLACEHOLDERS for the balance pass.
RollConfig.UnlockedBoostFromOdds = 1000
RollConfig.UnlockedBoostMax = 8
function RollConfig.UnlockedBoost(odds: number): number
	if odds <= RollConfig.UnlockedBoostFromOdds then
		return 1
	end
	return math.min(RollConfig.UnlockedBoostMax, 1 + math.log10(odds / RollConfig.UnlockedBoostFromOdds))
end

-- How long the roll animation takes at normal speed (seconds). PLACEHOLDER.
RollConfig.AnimationSeconds = 3.5 -- (Dec 30, user: base spin a bit faster, was 4.5) still slow on purpose: the Spin Speed skill tree nodes (and Quick Spin) are what makes it faster

-- Minimum seconds between rolls for one player at normal speed (enforced by the server). Keep it
-- just under AnimationSeconds so honest players are never blocked. PLACEHOLDER.
RollConfig.RollCooldown = 3.2 -- (Dec 30: was 4.2, kept 0.3 under AnimationSeconds)

-- INSTANT SPIN (a gamepass + a Settings toggle): the roll speed multiplier it gives. 10x = a 0.45s spin and the cooldown
-- shrinks to match (it never goes below MinCooldown). It replaces the normal speed while it is on (never stacks on top).
-- Dec 28 balance patch: 8 -> 10 so it stays clearly above a maxed Spin Speed tree + Quick Spin (7.5x). Tiers: tree 3x, tree + Quick Spin 7.5x, Instant Spin 10x.
RollConfig.InstantSpinSpeed = 7.8 -- (Dec 30: was 10; the base spin got faster, 4.5s -> 3.5s, so the multipliers were re-scaled to keep the same final times: maxed tree 1.5s, tree + Quick Spin 0.6s, Instant Spin 0.45s)

-- The server never allows rolls closer together than this, however fast the spin gets. PLACEHOLDER.
RollConfig.MinCooldown = 0.35

-- Speed multiplier a Quick Spin unlock gives (a gamepass later). At 2.5x a roll takes 0.8s and the
-- cooldown shrinks to match. PLACEHOLDER.
RollConfig.QuickSpinSpeed = 2.5

-- Pause between one auto roll finishing and the next one starting (seconds). PLACEHOLDER.
RollConfig.AutoRollPause = 0.75
-- (Dec 30, user) INSTANT SPIN owners: the breather between auto rolls is much shorter (0.75 -> 0.15), so the gap between two rolls is almost only the 0.45 s spin.
RollConfig.InstantAutoPause = 0.15

-- (Dec 25: the roll pity system (PityTiers) was removed on purpose; there is no guaranteed-rare mechanic any more.)

-- ROLL ANNOUNCEMENTS: a part rolled at this odds or rarer (1 in 100,000,000) is announced to every player on every
-- server ("X rolled a 1/N Head Name in R rolls!").
RollConfig.AnnounceOdds = 100000000

-- Cooldown for a player rolling at the given speed multiplier (1 = normal).
function RollConfig.CooldownFor(speed: number): number
	return math.max(RollConfig.RollCooldown / math.max(speed, 1), RollConfig.MinCooldown)
end

-- Seconds one spin takes for a player at this speed multiplier (shown next to the dice on screen).
function RollConfig.SpinSeconds(speed: number): number
	return RollConfig.AnimationSeconds / math.max(speed, 1)
end

-- PERMANENT LUCK (Dec 24, item 23): two more sources that add to the skill-tree luck (they are added to the "1 + skill luck" part, so they
-- count for rolls, Waves drops, Tower drops and Free Shop rolls alike). PLACEHOLDERS for the balance pass.
--   * every Index milestone you CLAIM gives +5% luck (4 milestones x 11 worlds = +220% for a full Index)
--   * every world you OWN beyond Woods gives +10% luck (all 10 = +100%)
RollConfig.IndexLuckPerClaim = 0.05
RollConfig.WorldLuckPerOwned = 0.1

-- ROLL DROPS (Dec 24): Golden Rolls and Lucky Rolls are VERY rare rewards. Where they come from (all PLACEHOLDERS for the balance pass):
--   * Waves: a chance on every kill (Gold enemies x15, bosses x25) plus the gold bonus (WavesConfig.GoldBonusPick) - together about 2 Golden Rolls an hour and 1 Lucky Roll every 2 hours
--     of steady farming. (Dec 25 balance check: the even 1-in-5 gold bonus alone gave ~30 of EACH an hour. Drop chances were 0.0004 / 0.00012.)
--   * Tower: a chance on every cleared floor (big bosses x4) - Golden 0.6%, Lucky 0.2%
--   * Center Arena: lies on the floor (one model of each at most, see CenterArenaService ROLL_CHANCE), carried home like other loot
--   * the Shop: rarely in stock (FreeShopService.GoldenRollChance / LuckyRollChance), for Bucks
RollConfig.Drops = {
	Waves = { GoldenRoll = 0.0001, LuckyRoll = 0.000025, GoldMultiplier = 15, BossMultiplier = 25 },
	Tower = { GoldenRoll = 0.006, LuckyRoll = 0.002, BigBossMultiplier = 4 },
}

return RollConfig


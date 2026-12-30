# Code samples

All files are Luau (Roblox). They are excerpts from the live game, so the modules they require (for example `PartTypes`, `Brainrots`, `DataService`) are not part of this repo.

```
scripts/
  shared/   runs on both client and server (ReplicatedStorage)
  client/   LocalScripts (StarterPlayerScripts)
  server/   server-only ModuleScripts (ServerStorage)
```

## Things worth reading

- **ClassEffects.lua** – a single table describes every class (damage, speed, toughness, healing, slow, splash, team buffs). Strength scales with how many of the 6 parts match the class, so the combat code never needs per-class special cases.
- **Assembler.lua** – validates a loadout and builds the character in 3D. The torso defines each limb's attachment point, so any mix of parts joins correctly.
- **GroupChestService.lua** – shows the server-authoritative pattern: the client only asks, the server checks station position and live group membership, then pays the reward once.
- **RollConfig.lua** – a typed config module used by both sides, so the UI can show the same numbers the server enforces.

## Intentionally not included

The roll odds logic, player data saving and purchase handling stay private, because they are the parts of a live game that should not be public.

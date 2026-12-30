# Build a Brainrot: Roblox Game Showcase

Portfolio repository for **Build a Brainrot**, a Roblox game I develop (scripting, UI, building, 3D models and effects).

**Play the game:** https://www.roblox.com/games/136104511760079

> Note: the game is made for a younger audience, so its look is deliberately blocky and studded (toy-brick style). I can also produce more detailed, higher-quality work when a project needs it.

![Bases and wave worlds](images/01-bases-and-waves-overview.jpg)

## The game in short

Roll for brainrot parts (head, torso, arms, legs) with different rarities, assemble them into your own characters, equip weapons and auras, and defend your base against waves. Characters belong to classes (Healer, Wizard, Controller, Support and more), and every class changes how a fight plays out.

## What I did on this project

| Area | What it covers |
| --- | --- |
| Scripting (Luau) | Roll system, character assembly from parts, class effects, wave progression, rewards, UI logic |
| UI design | HUD, shop, menus, icons, gamepass art, tutorial |
| Building | 11 unlockable base models and 11 themed wave maps |
| 3D modelling | Characters, weapons and auras, built from parts |
| VFX | Class-coloured beams and aura effects |

## Visual showcase

### Bases and wave maps
Eleven bases, each with its own theme, entrance and corner pieces, and eleven wave maps that connect to them.

| | |
| --- | --- |
| ![Golden Palace](images/09-base-golden-palace.jpg) | ![Void Citadel](images/10-base-void-citadel.jpg) |
| ![Candy base](images/11-base-candy.jpg) | ![Frost Igloo](images/12-base-frost-igloo.jpg) |
| ![Magma Forge](images/13-base-magma-forge.jpg) | ![Woods wave map](images/14-wave-map-woods.jpg) |

![Volcano wave map](images/15-wave-map-volcano.jpg)

### Characters and weapons
Characters are assembled from interchangeable parts. Weapons are physical melee weapons, each themed after a world.

![Characters and weapons](images/02-weapons-and-brainrots.jpg)
![Characters closeup](images/17-brainrots-closeup.jpg)
![Weapons closeup](images/16-weapons-closeup.jpg)
![Void Scythe](images/18-weapon-void-scythe.jpg)

### UI and icons
![UI overview](images/03-ui-overview.jpg)
![Main HUD](images/04-ui-hud.jpg)
![Shop](images/05-ui-shop.jpg)
![Gamepass icons](images/06-ui-gamepass-icons.jpg)
![Settings](images/07-ui-settings.jpg)

### Auras and class effects
![Auras and class beams](images/08-auras-and-class-beams.jpg)

## Code samples

Everything is Luau, written with `--!strict` typing. These are excerpts from the live game. Modules they depend on are not included, so they are meant to be read, not run on their own.

| File | What it shows |
| --- | --- |
| [`scripts/shared/ClassEffects.lua`](scripts/shared/ClassEffects.lua) | Data-driven class system: one table decides what each class does in a fight, scaled by how many classed parts a character has |
| [`scripts/shared/Assembler.lua`](scripts/shared/Assembler.lua) | Builds a 3D character from 6 parts, attaching limbs through joint attachments defined by the torso |
| [`scripts/shared/PartData.lua`](scripts/shared/PartData.lua) | Typed data model for a single character part |
| [`scripts/shared/RollConfig.lua`](scripts/shared/RollConfig.lua) | Shared tuning values for rolling, speeds, cooldowns and luck |
| [`scripts/client/BrainrotNameTags.client.lua`](scripts/client/BrainrotNameTags.client.lua) | Client script that shows name and power tags above characters |
| [`scripts/server/GroupChestService.lua`](scripts/server/GroupChestService.lua) | Server-side reward claim: validates position and live group membership before paying a one-time reward |

More detail in [`scripts/README.md`](scripts/README.md).

## Skills

Luau scripting, Roblox Studio, UI/UX design, environment building, low-poly and brick-style modelling, VFX, game balance and progression design. I have played Roblox for over 10 years and use AI tools daily as part of my workflow.

## Contact

Roblox: **TotallyNotJonh**

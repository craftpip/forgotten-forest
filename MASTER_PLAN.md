# MASTER DEVELOPMENT PLAN
## THE FORGOTTEN FOREST
### Roblox Procedural Cooperative Survival Horror

## 1. Project vision

Create an original Roblox survival-horror experience inspired by the gameplay loop of 99 Nights in the Forest.

Use my existing Roblox game as the foundation. Do not start from an empty project unless explicitly authorized.

The experience should combine:

- Procedural forest generation.
- Intense atmospheric horror.
- Survival management.
- Resource gathering.
- Exploration.
- Crafting.
- Base construction.
- Intelligent enemy AI.
- Stealth and movement-based survival.
- Cooperative multiplayer.
- Rescue missions.
- Progressive difficulty.
- A complete 99-night campaign.
- Endless survival.

The experience must have original creatures, assets, locations, interface designs, names, sounds and storyline.

### Confirmed requirements

- Engine: Roblox Studio.
- Programming language: Luau.
- Visual style: Low-poly stylized 3D.
- Camera: Switchable first-person and third-person.
- Game modes: Single-player and cooperative multiplayer.
- Initial multiplayer target: 1–5 players.
- Platforms: PC, mobile, tablet and console.
- World generation: Procedural.
- Horror intensity: Intense.
- Multiplayer architecture: Server-authoritative gameplay state.
- Campaign progression target: Day 99.
- Existing movement functionality must be preserved.

All numerical values in this specification are configurable initial balancing suggestions.

---

# 2. Non-negotiable development rules

1. Never modify the original game project.
2. Create an independent working copy.
3. Inspect the existing project before writing gameplay code.
4. Preserve existing movement mechanics.
5. Use Roblox-native services and supported APIs wherever practical.
6. Use Luau ModuleScripts and modular architecture.
7. Design multiplayer-compatible systems from the beginning.
8. Never trust gameplay-critical information supplied by clients.
9. Avoid unnecessary dependencies and external frameworks.
10. Reuse existing assets and systems wherever appropriate.
11. Implement features incrementally.
12. Test every completed milestone.
13. Keep the game playable throughout development.
14. Do not claim that features work without verification.
15. Do not publish publicly, purchase assets or enable monetization without approval.
16. Follow Roblox Community Standards and content maturity requirements.
17. Avoid copyrighted assets copied from the reference game.
18. Document all major decisions and implementation changes.

Maintain the following documents, using the existing development workflow where available:

- `IMPLEMENTATION_PLAN.md`
- `ARCHITECTURE.md`
- `CHANGELOG.md`
- `TEST_PLAN.md`
- `KNOWN_ISSUES.md`
- `BALANCING.md`

If the project is managed entirely within Studio, maintain equivalent documentation in an accessible project workspace.

---

# PHASE 0 — Duplicate and inspect the existing game

## 0.1 Project safety

Determine whether the existing project is managed through:

- Roblox Studio.
- Local RBXL or RBXLX files.
- Rojo.
- Git.
- Roblox Studio MCP.
- Another established workflow.

Use the existing workflow instead of introducing a new one unnecessarily.

Create a separate project copy with independent identifiers, development configuration and save-data namespaces.

If publishing a separate private experience is necessary, request authorization first.

Establish a backup and rollback point.

## 0.2 Existing functionality

The current game already supports:

- Walking and normal movement.
- Jumping.
- Crouching.
- Sprinting.
- Combined sprinting and crouching.
- Sprinting and dashing.
- An existing playable world.

Inspect:

- Character rigs.
- Humanoid configuration.
- Movement controller.
- Camera scripts.
- Input bindings.
- Animations.
- Physics.
- Collision groups.
- Existing RemoteEvents.
- Existing server and client scripts.
- Terrain.
- Lighting.
- Available assets.
- Current performance.

Identify which systems can be reused directly.

Do not assume that sprint-crouching is a slide. Inspect its existing behaviour.

## Acceptance criteria

- Original project remains unchanged.
- Independent copy launches successfully.
- All existing movement mechanics function identically.
- Existing limitations and bugs are documented.
- Implementation checklist is created.

---

# PHASE 1 — Technical architecture

## 1.1 Suggested Roblox hierarchy

Adapt this structure to the existing project. Do not reorganize working scripts unnecessarily.

```text
ReplicatedStorage
├── Shared
│   ├── Config
│   ├── Types
│   ├── ItemDefinitions
│   ├── RecipeDefinitions
│   ├── EnemyDefinitions
│   ├── BiomeDefinitions
│   └── Utilities
├── Remotes
└── ClientAssets

ServerScriptService
├── ServerBootstrap
└── Services
    ├── RunService
    ├── WorldGenerationService
    ├── TimeService
    ├── SurvivalService
    ├── InventoryService
    ├── InteractionService
    ├── ResourceService
    ├── CampfireService
    ├── CraftingService
    ├── BuildingService
    ├── CombatService
    ├── EnemyService
    ├── EncounterService
    ├── QuestService
    ├── WeatherService
    ├── ProgressionService
    └── SaveService

ServerStorage
├── WorldTemplates
├── EnemyModels
├── ResourceModels
├── StructureModels
├── LootTemplates
└── QuestTemplates

StarterPlayer
└── StarterPlayerScripts
    ├── ExistingMovementController
    ├── InputController
    ├── CameraController
    ├── InteractionController
    ├── InventoryController
    ├── BuildingController
    ├── CombatController
    ├── AudioController
    └── EffectsController

StarterGui
├── HUD
├── Inventory
├── Crafting
├── Map
├── BuildMenu
└── Settings

Workspace
├── GeneratedWorld
├── Camp
├── Resources
├── Structures
├── Enemies
├── DroppedItems
└── RuntimeObjects
```

RunService under the custom Services directory represents a proposed game-run manager, not Roblox's built-in RunService. Rename it to GameRunService if necessary to avoid ambiguity.

## 1.2 Server responsibilities

The server must control:

- World seed and generation.
- Game-run state.
- Time and day progression.
- Player survival statistics.
- Inventory contents.
- Item ownership.
- Resource collection.
- Crafting.
- Structure placement.
- Damage and combat outcomes.
- Enemy AI.
- Enemy spawning.
- Loot generation.
- Campfire state.
- Quests.
- Rewards.
- Persistent data.

## 1.3 Client responsibilities

The client controls:

- Input.
- Camera.
- Responsive movement presentation.
- Local animations where appropriate.
- User interfaces.
- Cosmetic effects.
- Audio presentation.
- Interaction indicators.
- Building placement previews.

The client may request an action but cannot decide its authoritative outcome.

## 1.4 Networking

Use appropriate RemoteEvents and RemoteFunctions.

Validate:

- Argument types.
- Numeric ranges.
- Player state.
- Distance to interaction targets.
- Item ownership.
- Resource availability.
- Attack cooldowns.
- Permissions.
- Request frequency.

Apply per-action rate limiting.

Prevent item duplication and unauthorized state changes.

Keep temporary run state in server memory. Do not write every gameplay change to persistent storage.

## 1.5 Game-run state machine

Implement the following states:

```text
Initializing
    ↓
GeneratingWorld
    ↓
WaitingForPlayers
    ↓
Daytime
    ↓
Sunset
    ↓
Nighttime
    ↓
Dawn
    ↓
NextDay / Victory / Defeat
    ↓
EndlessMode / ReturnToLobby
```

Ensure state transitions cannot trigger twice.

## Acceptance criteria

A local Studio server with multiple test clients shares a consistent authoritative game state.

---

# PHASE 2 — Movement, camera and cross-platform controls

## 2.1 Preserve movement

Retain the existing:

- Walking.
- Jumping.
- Crouching.
- Sprinting.
- Sprint-crouching.
- Sprint-dashing.

Integrate new functionality through adapters or minimal modifications.

## 2.2 Movement state integration

Expose a reliable representation of the player's movement state for:

- Stamina consumption.
- Enemy detection.
- Footstep generation.
- Animation transitions.
- Combat restrictions.
- Environmental effects.

Movement states should reflect the actual existing controller.

Support appropriate transitions for:

- Idle.
- Walking.
- Running.
- Crouching.
- Sprint-crouching.
- Dashing.
- Airborne.
- Downed.
- Dead.

## 2.3 Camera

Use Roblox's built-in camera functionality where possible.

Implement:

- First-person mode.
- Third-person mode.
- Camera toggle.
- Camera collision.
- Adjustable sensitivity.
- Configurable field of view.
- Smooth transitions.
- Optional head bobbing.
- Optional camera shake.
- Sprint field-of-view effects.
- Correct camera behaviour while crouching and dashing.

Ensure both camera modes support combat, gathering and interaction.

First-person mode must not introduce excessive avatar clipping or obstructed vision.

## 2.4 Cross-platform input

Use the Roblox Input Action System where compatible with the existing project, or retain established ContextActionService bindings if appropriate.

Proposed controls:

| Action | PC | Mobile | Controller |
|---|---|---|---|
| Move | WASD | Thumbstick | Left stick |
| Camera | Mouse | Touch drag | Right stick |
| Jump | Space | Jump button | A/Cross |
| Sprint | Shift | Sprint button | Left stick press |
| Crouch | Ctrl | Crouch button | B/Circle |
| Dash | Q | Dash button | Right shoulder |
| Interact | E | Context button | X/Square |
| Attack | Left click | Attack button | Right trigger |
| Aim | Right click | Aim button | Left trigger |
| Inventory | Tab | Inventory button | Menu shortcut |
| Camera toggle | V | Camera button | Assigned D-pad direction |
| Map | M | Map button | Assigned D-pad direction |

These bindings are suggestions. Resolve conflicts against existing controls and Roblox's default controls.

Mobile UI must remain usable without cluttering the screen.

Support:

- Hold and toggle options for crouch and sprint.
- Device-specific input prompts.
- Switching between available input devices.
- Controller-friendly inventory navigation.
- Touch-friendly construction controls.

## Acceptance criteria

All movement features and camera modes function on keyboard, touchscreen and gamepad.

---

# PHASE 3 — Procedural world generation

This is a foundational game system.

Every new survival run must generate a unique forest using a server-controlled seed.

## 3.1 World configuration

Initial proposed parameters:

- Prototype map: 1,024 × 1,024 studs.
- Initial expanded world: approximately 2,048 × 2,048 studs.
- Logical chunk size: approximately 128 × 128 studs.
- Central campsite clearing.
- Configurable terrain height.
- Configurable biome distribution.
- Configurable resource density.
- Configurable world boundaries.

Expand map sizes only after performance testing.

## 3.2 Generation pipeline

Generate the world in the following order:

1. Create the world seed.
2. Generate a coarse height map.
3. Allocate biome regions.
4. Reserve the central campsite.
5. Place major landmarks.
6. Place rescue objectives.
7. Establish navigable routes.
8. Generate terrain.
9. Place buildings and caves.
10. Place trees and vegetation.
11. Place resource nodes.
12. Place loot containers.
13. Establish enemy spawn zones.
14. Validate world accessibility.
15. Spawn players after the initial area is ready.

## 3.3 Deterministic generation

Use Roblox-supported seeded random generation.

Maintain separate deterministic random streams for:

- Terrain.
- Biomes.
- Landmarks.
- Vegetation.
- Resources.
- Loot.
- Encounters.

Where practical, derive random streams from the world seed and logical chunk coordinates.

Avoid generation results that depend on unpredictable iteration order or player exploration order.

Store a generator version alongside every saved seed.

The same seed and generator version should reproduce the same initial world layout.

Persist later modifications separately.

## 3.4 World regions

Organize the world into increasing danger zones.

Zone 1 — Starting forest:

- Campsite.
- Basic wood.
- Stone.
- Berries.
- Rabbits.
- Starter cabins.

Zone 2 — Dense forest:

- Wolves.
- Abandoned structures.
- Better loot.
- First rescue location.

Zone 3 — Wetlands:

- Mud.
- Swamps.
- Poisonous hazards.
- Rare plants.
- Second rescue location.

Zone 4 — Frozen wilderness:

- Snow.
- Cold exposure.
- Strong predators.
- Better minerals.
- Third rescue location.

Zone 5 — Corrupted forest:

- Supernatural activity.
- Abandoned research facilities.
- Rare materials.
- Final rescue location.

Zone 6 — Forbidden region:

- Endgame encounters.
- Major ruins.
- Final story objective.
- Extremely dangerous enemies.

Start development with one biome and introduce additional biomes incrementally.

## 3.5 Points of interest

Create reusable templates for:

- Cabins.
- Abandoned camps.
- Watchtowers.
- Caves.
- Mines.
- Fishing huts.
- Graveyards.
- Ruins.
- Bunkers.
- Laboratories.
- Enemy settlements.
- Survivor shelters.
- Supply caches.
- Crash sites.

Each template should define placement bounds, biome compatibility, terrain requirements, loot markers, entry points and enemy spawn markers.

## 3.6 World validation

Guarantee:

- A navigable campsite.
- Safe spawn positions.
- Enough starting resources.
- Reachable mandatory objectives.
- No overlapping major structures.
- No buried entrances.
- No impossible rescue locations.
- No inaccessible quest items.
- No dangerous enemies spawning inside starter protection.

Use bounded generation retries and fallback placement rules.

Test many seeds automatically before expanding content.

## 3.7 Streaming and performance

Evaluate and configure Workspace instance streaming.

Use logical chunks for generation bookkeeping, activation and optimization.

Do not confuse Roblox client instance streaming with server-side procedural generation.

Keep authoritative resource, quest and structure state independent from whether a client currently has its corresponding objects streamed in.

Do not delete persistent world state merely because players move away.

Batch expensive generation operations to avoid freezing the server.

## Acceptance criteria

- Different seeds produce different forests.
- Identical seeds and generator versions reproduce equivalent initial layouts.
- Every test world has valid starting resources and reachable objectives.
- Multiple players see the same world.
- Generation performs acceptably on target devices.

---

# PHASE 4 — Day/night and survival mechanics

## 4.1 Initial timings

- Daytime: 180 seconds.
- Sunset transition: 15 seconds.
- Nighttime: 90 seconds.
- Dawn transition: 15 seconds.

Total physical cycle: 300 seconds.

Provide shorter development-only test cycles.

## 4.2 Environment

Synchronize authoritative time across players.

Control:

- Lighting.ClockTime.
- Sunlight.
- Ambient lighting.
- Atmosphere.
- Fog.
- Color correction.
- Sky.
- Environmental sounds.

Provide a visible sunset warning.

Ensure gameplay-critical visibility is reasonably consistent across graphics settings.

## 4.3 Player attributes

Initial maximum values:

- Health: 100.
- Hunger: 100.
- Stamina: 100.

Health decreases from enemies, starvation, environmental hazards and configured fall damage.

Hunger decreases over time and through selected strenuous actions.

Stamina decreases when sprinting, dashing and performing heavy actions.

Stamina regenerates while resting or moving normally.

Later status effects:

- Cold.
- Poison.
- Bleeding.
- Burning.
- Exhaustion.
- Fear.
- Temporary buffs.

Do not introduce every status effect during the MVP.

## Acceptance criteria

The player can complete a full day/night cycle while health, hunger and stamina behave consistently.

---

# PHASE 5 — Interaction, items and inventory

Create a unified interaction system.

Support:

- Item pickup.
- Resource harvesting.
- Doors.
- Loot containers.
- Campfire fuel.
- Crafting stations.
- NPC interactions.
- Rescue actions.
- Reviving.
- Equipment use.

Use ProximityPrompt where suitable, or integrate a custom interaction system with equivalent cross-platform support.

Validate all important interactions on the server.

## Inventory

Implement:

- Five-slot hotbar.
- Starting backpack capacity of eight slots.
- Upgradable backpacks.
- Stackable items.
- Item swapping.
- Dropping.
- Equipment.
- Food consumption.
- Shared storage.
- Quest item handling.

Use stable item definition IDs.

Give non-stackable unique items individual identifiers when required.

Item definitions should support:

- Display name.
- Category.
- Stack limit.
- Icon.
- World model.
- Rarity.
- Durability.
- Fuel value.
- Food value.
- Damage.
- Equipment properties.
- Crafting properties.

Prevent duplicate ownership and inventory overflow.

Inventory operations must be atomic at the gameplay level.

## Acceptance criteria

Multiple players can interact with the same item without duplicating it.

---

# PHASE 6 — Resource gathering and campfire

## 6.1 Starting resources

- Wood.
- Sticks.
- Stone.
- Fiber.
- Scrap.
- Coal.
- Berries.
- Meat.
- Animal hides.
- Seeds.
- Fuel.
- Rare minerals.

Implement reusable resource-node definitions.

Resource nodes support:

- Health or durability.
- Required tools.
- Gathering speed.
- Loot quantity.
- Visual state.
- Respawn or regrowth rules.

## 6.2 Gathering

Implement:

- Tree chopping.
- Mining rocks.
- Collecting plants.
- Gathering berries.
- Salvaging abandoned objects.
- Hunting.
- Collecting fuel.

Trees should transition to stumps or use controlled falling animations.

Avoid unnecessary physical debris.

## 6.3 Campfire

The campfire is the central survival mechanic.

Implement:

- Lighting.
- Extinguishing.
- Relighting.
- Fuel consumption.
- Different fuel values.
- Fuel capacity.
- Protective radius.
- Upgrade progression.
- Cooking.
- Weather interactions.
- Campfire effects and sounds.
- Low-fuel warnings.

Starting campfire should be unlit, with accessible starter fuel nearby.

## 6.4 Campfire levels

| Level | Suggested protection radius | Region unlocked |
|---|---:|---|
| 1 | 30 studs | Starting forest |
| 2 | 45 studs | Dense forest |
| 3 | 60 studs | Wetlands |
| 4 | 75 studs | Frozen wilderness |
| 5 | 90 studs | Corrupted forest |
| 6 | 110 studs | Forbidden region |

All distances are provisional.

Separate permanent upgrade progress from remaining burn fuel.

The fire going out removes active protection but does not erase completed upgrades.

## 6.5 Protection rules

- Selected supernatural enemies retreat or hesitate near strong campfire light.
- Wildlife may enter the campsite.
- Hostile human-like enemies may attack the campsite.
- Certain advanced monsters may challenge the protective boundary.
- Enemies must not become permanently stuck around the radius.

Server-side protection logic must not depend entirely on client-rendered light effects.

## Acceptance criteria

Players can gather fuel, maintain the campfire, upgrade it and survive the first night.

---

# PHASE 7 — Wildlife and combat

## Wildlife

Passive:

- Rabbits.
- Deer.
- Birds.
- Fish.

Hostile:

- Wolves.
- Alpha wolves.
- Wild boars.
- Bears.
- Biome-specific predators.

Implement reusable AI behaviour states:

- Idle.
- Wander.
- Patrol.
- Investigate.
- Chase.
- Attack.
- Flee.
- Retreat.
- Dead.

Use PathfindingService and server-side spatial queries where appropriate.

Avoid recalculating every enemy path every frame.

## Combat

Melee weapons:

- Club.
- Axe.
- Knife.
- Spear.
- Heavy melee weapon.

Ranged weapons:

- Slingshot.
- Bow.
- Crossbow.
- Advanced fictional ranged equipment.

Utility equipment:

- Torch.
- Flashlight.
- Flares.
- Distractions.
- Traps.

Implement:

- Attack animations.
- Server-validated hit detection.
- Weapon range.
- Attack cooldown.
- Stamina consumption.
- Projectiles.
- Ammunition.
- Damage.
- Armor.
- Hit reactions.
- Loot drops.

The existing dash should support evasion without granting uncontrolled invulnerability.

Client effects may be immediate, but damage must be validated by the server.

## Death

Implement:

- Solo defeat.
- Multiplayer downed state.
- Teammate revival.
- Bleed-out timer.
- Item dropping or retention rules.
- Spectator mode.
- Team-wipe defeat.

Prevent exploits involving disconnecting, resetting or dying repeatedly.

## Acceptance criteria

Players can defeat ordinary enemies, evade attacks, receive damage and recover or lose a run correctly.

---

# PHASE 8 — Intense horror and stealth

This phase defines the unique identity of the game.

## 8.1 Main creature — The Hollow Stalker

Working name.

Design an original supernatural entity with an unsettling silhouette and unnatural movement.

The creature should not visually reproduce the Deer from 99 Nights in the Forest.

Behaviour:

- Mostly active during nighttime.
- Observes players from a distance.
- Hides behind environmental obstacles.
- Investigates noise.
- Tracks last-known player locations.
- Pursues vulnerable players.
- Reacts to strong light.
- Retreats when sufficiently repelled.
- Becomes more dangerous as the campaign progresses.
- Cannot initially be defeated through normal weapons.

## 8.2 AI state machine

```text
Dormant
    ↓
Roaming
    ↓
Observing
    ↓
Investigating
    ↓
Stalking
    ↓
Pursuing
    ↓
Attacking
    ↓
Searching / Repelled
    ↓
Roaming
```

Do not make enemies omniscient.

Use perception-based decisions.

## 8.3 Detection

Consider:

- Player distance.
- Line of sight.
- Movement speed.
- Crouching.
- Sprinting.
- Dashing.
- Footstep surfaces.
- Flashlight usage.
- Light exposure.
- Environmental concealment.
- Recent noises.

Suggested relative movement noise:

| Movement | Noise multiplier |
|---|---:|
| Crouching | 0.25 |
| Walking | 1.0 |
| Sprinting | 2.0 |
| Dash | 3.0 brief pulse |

Use a tunable noise-event system instead of relying entirely on physical audio playback.

Enemies investigate the position where a noise occurred.

## 8.4 Horror encounters

Introduce progressively:

- Distant silhouettes.
- Footsteps behind players.
- Rustling vegetation.
- Unexplained sounds.
- Creatures watching from trees.
- Sudden periods of silence.
- Shadows near the camp boundary.
- Fake distress signals generated by fictional NPCs.
- Temporary flashlight malfunctions.
- Environmental anomalies.

Horror events must respect gameplay fairness and accessibility settings.

Do not use permanent unavoidable screen obstruction.

## 8.5 Fear system

Optional internal fear meter affected by:

- Darkness.
- Isolation.
- Nearby supernatural enemies.
- Time spent away from camp.
- Dangerous encounters.

Fear may alter:

- Breathing sounds.
- Heartbeat audio.
- Subtle visual effects.
- Environmental sound presentation.

Do not make the fear system excessively disruptive.

## 8.6 Additional monsters

Introduce later:

- The Mimic: produces misleading environmental sounds.
- The Burrower: emerges from marked underground areas.
- The Watcher: observes and follows isolated players.
- The Wraith: appears during selected weather conditions.
- The Corrupted: hostile creatures associated with deeper biomes.

These are provisional original designs.

## 8.7 Horror director

Create a server-side encounter director that considers:

- Current physical night.
- Campaign progression.
- Player count.
- Player health.
- Player isolation.
- Current threats.
- Recent encounters.
- Time since the last major scare.
- Difficulty settings.

Alternate tension, danger and recovery.

Avoid continuous overwhelming attacks.

## Acceptance criteria

A player can experience a frightening nighttime encounter and survive through stealth, intelligent movement or retreating to camp.

---

# PHASE 9 — Crafting and base building

## 9.1 Crafting progression

Tier 1:

- Basic axe.
- Torch.
- Storage box.
- Basic bed.
- Camp map.
- Farm plot.

Tier 2:

- Improved axe.
- Backpack upgrades.
- Spear.
- Bow.
- Bandages.
- Wooden fences.
- Compass.
- Basic traps.

Tier 3:

- Cooking station.
- Reinforced walls.
- Gates.
- Advanced storage.
- Better beds.
- Fuel processing.

Tier 4:

- Advanced weapons.
- Armor.
- Watchtower.
- Medical station.
- Advanced traps.
- Weather protection.

Tier 5:

- Automated resource processing.
- Advanced power equipment.
- High-tier defenses.
- Advanced medical equipment.
- Endgame progression devices.

Recipes must be data-driven.

Every crafting request must validate materials, station tier, permissions, capacity and unlock requirements.

## 9.2 Building

Support:

- Walls.
- Fences.
- Gates.
- Floors.
- Foundations.
- Roofs.
- Shelters.
- Beds.
- Storage.
- Crafting stations.
- Cooking stations.
- Farms.
- Watchtowers.
- Traps.
- Lighting.
- Processing machines.

Placement mechanics:

- Transparent placement preview.
- Rotation.
- Optional grid snapping.
- Collision validation.
- Distance limits.
- Material costs.
- Structure health.
- Repair.
- Dismantling.
- Refund rules.

Client generates previews.

Server validates final placement.

Prevent blocking essential campsite services, mandatory paths and rescue objectives.

Set a configurable camp construction limit to control performance.

## Acceptance criteria

Players can cooperate to construct a functional base without overlapping invalid structures or duplicating materials.

---

# PHASE 10 — Food, cooking, farming and fishing

Food sources:

- Berries.
- Mushrooms.
- Vegetables.
- Raw meat.
- Cooked meat.
- Fish.
- Stew.
- Emergency rations.

Implement hunger restoration and optional buffs.

Cooking:

- Campfire cooking.
- Cooking station recipes.
- Cooking timers.
- Meal preparation.
- Shared food supplies.

Farming:

- Farm plots.
- Seeds.
- Planting.
- Watering.
- Growth stages.
- Harvesting.
- Seed recovery.
- Rare crops.

Fishing:

- Fishing rods.
- Fishable water zones.
- Simple cross-platform fishing interaction.
- Multiple fish types.
- Rare catches.

Food production should become more efficient as the camp develops.

---

# PHASE 11 — Exploration and progression

## World map

Implement:

- Generated map representation.
- Fog of war.
- Player position.
- Campsite marker.
- Discovered landmarks.
- Teammate markers.
- Quest locations.
- Custom waypoints.
- Compass.

Use a lightweight map representation instead of rendering an expensive duplicate of the entire world.

Map progression should reveal new areas as campfire levels and exploration progress increase.

## Loot

Create weighted loot tables.

Rarity:

- Common.
- Uncommon.
- Rare.
- Epic.
- Legendary.

Containers:

- Crates.
- Medical cabinets.
- Supply boxes.
- Abandoned backpacks.
- Locked containers.
- Rare caches.
- Boss rewards.

Use guaranteed placement for mandatory progression items.

Do not allow bad randomness to make a campaign impossible.

## Biomes

Implement the additional biomes defined in Phase 3.

Each biome needs:

- Distinct colors and atmosphere.
- Environmental assets.
- Resource tables.
- Wildlife.
- Enemy encounters.
- Buildings.
- Environmental hazards.
- Unique rewards.

---

# PHASE 12 — Rescue missions and story

Create four missing-survivor missions.

Survivor 1:

- Abandoned forest shelter.
- Basic wildlife encounter.

Survivor 2:

- Underground mine.
- Stronger enemies and navigation challenge.

Survivor 3:

- Remote research bunker.
- Puzzle or equipment requirement.

Survivor 4:

- Corrupted forest facility.
- Major encounter and story revelation.

Rescue flow:

1. Discover a clue.
2. Reveal approximate location.
3. Travel to the objective.
4. Complete the encounter.
5. Unlock the survivor.
6. Escort the survivor to camp.
7. Confirm rescue.
8. Receive progression benefits.

Implement NPC pathfinding, following, recovery from stuck positions and safe fallback behaviour.

Rescued survivors may contribute:

- Food.
- Crafting.
- Medical support.
- Resource processing.
- Campaign progression.

Storytelling through:

- Documents.
- Radio messages.
- Missing-person posters.
- Research notes.
- Environmental clues.
- Original creature lore.

Every generated world must contain all mandatory rescue objectives.

---

# PHASE 13 — Raids, dungeons and bosses

Introduce an original hostile faction.

Enemy roles:

- Scout.
- Melee attacker.
- Ranged attacker.
- Heavy attacker.
- Leader.

Camp raids:

- Advance warning.
- Defined enemy budget.
- Scaling difficulty.
- Structure damage.
- Coordinated attack behaviour.
- Clear completion conditions.
- Rewards.

Dungeons:

- Caves.
- Underground bunkers.
- Abandoned laboratories.
- Enemy strongholds.
- Rare treasure rooms.

Boss requirements:

- Distinct behaviour.
- Telegraphing of major attacks.
- Multiple phases.
- Fair opportunities to evade.
- Appropriate multiplayer scaling.
- Unique rewards.

Do not increase difficulty purely by giving enemies excessive health.

---

# PHASE 14 — Weather and world events

Weather:

- Clear skies.
- Rain.
- Thunderstorms.
- Heavy fog.
- Strong winds.
- Snowstorms.
- Heat waves.

Effects:

- Visibility.
- Campfire fuel consumption.
- Temperature.
- Enemy behaviour.
- Movement where appropriate.
- Environmental hazards.

Random events:

- Supply drops.
- Merchant arrivals.
- Strange radio transmissions.
- Wildlife migrations.
- Supernatural anomalies.
- Unexpected raids.
- Rare encounters.
- Meteor events.
- Temporary resource opportunities.

Use an event scheduler with cooldowns and compatibility rules.

Avoid triggering multiple incompatible major events simultaneously.

---

# PHASE 15 — Trading and animal companions

## Merchants

Implement travelling NPC merchants.

Features:

- Rotating inventories.
- Resource exchange.
- Equipment upgrades.
- Rare supplies.
- Progression-dependent availability.

Validate all transactions server-side.

## Animal companions

Implement:

- Taming.
- Feeding.
- Following.
- Staying.
- Defensive behaviour.
- Companion health.
- Recovery.
- Companion limits.

Avoid generating uncontrolled numbers of active AI companions.

Companions must recover from navigation problems.

---

# PHASE 16 — Complete 99-night campaign

Maintain separate counters for:

- Physical nights survived.
- Displayed campaign day.
- Current time.
- Survivors rescued.
- Unique bed upgrades.
- Campfire level.
- Completed objectives.
- Total run duration.

## Accelerated progression

Initial proposed formula:

```text
CampaignAdvance =
    1
    + RescuedSurvivorCount
    + UniqueBedUpgradeCount
```

Initial maximum:

- Four rescued survivors.
- Four unique bed upgrades.
- Maximum advancement of nine campaign days per physical night.

Only count eligible unique upgrades.

Duplicate beds must not create unlimited progression.

Apply campaign advancement once per completed physical night.

Never allow skipped campaign-day numbers to skip mandatory story or difficulty triggers.

## Difficulty progression

| Campaign days | Gameplay focus |
|---|---|
| 1–5 | Introduction |
| 6–15 | Wildlife and early exploration |
| 16–30 | Construction and first major raids |
| 31–50 | Advanced biomes and creatures |
| 51–75 | Dungeons and strongholds |
| 76–98 | Endgame challenges |
| 99 | Story resolution and victory |

Balance difficulty using both campaign progression and actual player readiness.

## Victory

Trigger the ending when campaign progression reaches or exceeds 99.

Support:

- Basic survival ending.
- Complete rescue ending.
- Additional secret ending where appropriate.
- Victory rewards.
- Survival statistics.

## Endless mode

Players may continue surviving after victory.

Introduce:

- Increasing challenge.
- Rare events.
- Optional bosses.
- Survival records.
- Achievements.

## Hardcore mode

Add after normal difficulty is balanced.

Potential modifiers:

- Higher enemy aggression.
- Reduced resource availability.
- Shorter days.
- Longer nights.
- Stronger environmental hazards.
- Limited revivals.
- More dangerous supernatural encounters.

---

# PHASE 17 — Classes and permanent progression

Initial classes:

- Survivor.
- Lumberjack.
- Scout.
- Hunter.
- Medic.
- Engineer.
- Farmer.
- Beastmaster.
- Defender.

Each class supports:

- Starting equipment.
- Passive abilities.
- Unique strengths.
- Class progression.
- Unlockable upgrades.

Keep class abilities balanced in solo and cooperative play.

Players should not be forced to purchase a specific class to complete the game.

Permanent progression:

- Class unlocks.
- Class experience.
- Achievements.
- Cosmetics.
- Camp decorations.
- Survival records.
- Difficulty unlocks.

Separate permanent progression from temporary run inventory.

Do not implement monetization until separately approved.

---

# PHASE 18 — Lobby and multiplayer sessions

The gameplay architecture must already support multiplayer before this phase.

Create a Roblox experience with two places when authorized:

1. Lobby place.
2. Survival place.

## Lobby features

- Solo play.
- Create party.
- Join party.
- Invite friends.
- Select difficulty.
- Select character class.
- Set party size.
- Ready status.
- Start expedition.
- Continue saved run where supported.
- Achievements.
- Settings.

## Session creation

Use TeleportService to move parties into reserved survival servers.

Solo mode uses a one-player survival session with the same underlying gameplay systems.

Party members must receive the same run identity.

The survival server generates the procedural world.

Use MemoryStoreService only where temporary cross-server coordination is needed.

## Cooperative gameplay

Support:

- Shared campfire.
- Shared world.
- Shared campaign progression.
- Individual inventories.
- Shared storage.
- Item transfers.
- Cooperative gathering.
- Cooperative combat.
- Team revival.
- Spectating.
- Teammate markers.
- Reconnection policy.

Initial maximum: five players.

## Scaling

Scale enemy budgets, raids and resource availability according to active or eligible player count.

Do not simply multiply every enemy's health by the number of players.

Prevent joining and leaving from being used to manipulate rewards or encounter difficulty.

## Failure handling

Handle:

- Teleport failures.
- Partial party teleports.
- Player disconnection.
- Player rejoining.
- Server shutdown.
- Empty sessions.
- Invalid run identifiers.

TeleportService must be tested in an authorized privately published experience because normal Studio playtesting does not support live teleport behaviour.

---

# PHASE 19 — Saving and persistence

## Profile data

Persist:

- Unlocked classes.
- Class experience.
- Achievements.
- Cosmetics.
- Settings.
- Survival records.
- Permanent rewards.

## Run data

Persist:

- Run ID.
- World seed.
- Generator version.
- Physical nights.
- Campaign day.
- Current cycle state.
- Campfire upgrades and fuel.
- Player inventory.
- Player survival attributes.
- Player equipment.
- Constructed structures.
- Storage contents.
- Depleted resource nodes.
- Looted containers.
- Rescued survivors.
- Quest progression.
- Important encounter state.
- Companion state.

Store compact serialized data rather than Roblox Instance objects.

Use stable world and entity IDs.

Reconstruct the base world from its seed and apply saved modifications.

## Save policy

Initial proposal:

- Autosave at dawn.
- Save after major objectives.
- Periodic profile saving.
- Controlled save-and-exit.
- Best-effort shutdown saving.
- Reconnection recovery.

Use DataStoreService with protected error handling, retry policies and appropriate request budgeting.

Use UpdateAsync where concurrent writes require atomic updates.

Implement session ownership or equivalent concurrency protection.

Prevent multiple servers from loading and modifying the same active saved run independently.

Separate development and production data.

Do not enable Studio access to production data without authorization.

---

# PHASE 20 — UI, sound and visual identity

## Gameplay HUD

Display:

- Health.
- Hunger.
- Stamina.
- Campaign day.
- Day/night indicator.
- Remaining cycle time.
- Hotbar.
- Interaction prompts.
- Active objective.
- Rescue progress.
- Campfire fuel when relevant.
- Status effects.
- Raid warnings.

## Interfaces

Create:

- Inventory.
- Crafting.
- Construction.
- Map.
- Merchant menu.
- Class selection.
- Party management.
- Settings.
- Spectator interface.
- Death screen.
- Victory screen.
- Survival statistics.

All interfaces must support PC, touch and gamepad.

Use responsive layouts, safe screen areas and appropriate touch target sizes.

## Low-poly art direction

Use:

- Simplified stylized trees.
- Angular rocks.
- Low-poly terrain details.
- Original stylized creatures.
- Consistent materials.
- Restrained color palettes.
- Strong environmental silhouettes.
- Warm campsite colors.
- Cool nighttime colors.
- Atmospheric biome variation.

Avoid unnecessary photorealistic assets.

## Audio

Use spatial audio for:

- Footsteps.
- Wildlife.
- Monster movement.
- Campfire.
- Wind.
- Rain.
- Thunder.
- Gathering.
- Combat.
- Environmental anomalies.

Use appropriate directional cues.

Audio must not be the only means of communicating important gameplay information.

## Accessibility

Include:

- Camera sensitivity.
- Camera mode selection.
- Reduced camera shake.
- Reduced flashing.
- Reduced head bobbing.
- Volume controls.
- Subtitles where appropriate.
- UI scaling.
- Readable danger indicators.
- Graphics settings.
- Configurable horror presentation effects.

Intense horror should rely on atmosphere and suspense rather than graphic gore.

Complete the applicable Roblox content maturity questionnaire accurately before release.

---

# PHASE 21 — Security and performance

## Security testing

Test against:

- Invalid RemoteEvent arguments.
- RemoteEvent spam.
- Item duplication.
- Crafting without ingredients.
- Resource harvesting from impossible distances.
- Unauthorized inventory changes.
- Invalid damage requests.
- Invalid building placement.
- Unauthorized rewards.
- Invalid quest completion.
- Movement exploits.
- Reconnection exploits.
- Concurrent save conflicts.

Account for the existing sprint and dash speeds when validating movement.

Do not punish legitimate players solely because of lag or an isolated movement anomaly.

## Performance

Evaluate:

- Instance streaming.
- Terrain complexity.
- Vegetation density.
- Mesh complexity.
- Particle effects.
- Dynamic lights.
- Shadow rendering.
- Server memory.
- Client memory.
- Enemy count.
- Pathfinding frequency.
- Replication volume.
- Remote request frequency.
- World generation duration.
- Save request budgets.

Use:

- Event-driven logic.
- Controlled AI update intervals.
- Spatial partitioning where useful.
- Asset reuse.
- Appropriate level of detail.
- Object pooling where measurements justify it.
- Distance-based activation.
- Cleanup of connections and runtime objects.

Avoid separate high-frequency loops for every tree, resource or inactive enemy.

## Initial performance goals

Provisional targets:

- At least 30 FPS on representative lower-end mobile devices.
- Approximately 60 FPS on capable PC hardware.
- Responsive controls during active combat.
- No sustained server stalls during generation.
- Stable memory over long survival sessions.

Measure performance rather than assuming targets are achieved.

---

# PHASE 22 — Testing and release

## Required tests

### Original functionality

Verify after each major phase:

- Walking.
- Jumping.
- Crouching.
- Sprinting.
- Sprint-crouching.
- Sprint-dashing.

### Procedural generation

- Generate at least 100 test seeds before initial release.
- Validate campsite placement.
- Validate starting resources.
- Validate mandatory quest locations.
- Validate navigable routes.
- Validate deterministic generation.

### Multiplayer

- One-player run.
- Two-player run.
- Five-player run.
- Simultaneous item pickup.
- Shared crafting.
- Shared combat.
- Player disconnect.
- Player reconnect.
- Team defeat.

### Platform tests

- Keyboard and mouse.
- Touchscreen.
- Gamepad.
- Different screen sizes.
- First-person camera.
- Third-person camera.

Use Studio's client/server testing, multi-client testing and device emulation. Conduct actual hardware testing where possible.

### Survival tests

- First night.
- Campfire extinguished.
- Campfire relit.
- Starvation.
- Combat damage.
- Stealth escape.
- Revival.
- Construction.
- Raids.
- All rescue objectives.
- Campaign day 99.
- Endless mode.

### Persistence tests

- Save and resume.
- Failed save.
- Reconnection.
- Duplicate save request.
- Server shutdown.
- Generator version compatibility.
- Corrupted or missing save fields.

## Development tools

Create Studio-only or explicitly authorized developer tools for:

- Set world seed.
- Regenerate test world.
- Skip time.
- Skip campaign day.
- Add resources.
- Spawn enemies.
- Trigger weather.
- Trigger raids.
- Adjust hunger and stamina.
- Upgrade campfire.
- Teleport to objectives.
- Complete test quests.
- Inspect AI states.
- View detection radius.
- View noise events.
- Inspect generation validation.
- Display performance statistics.

Disable unauthorized access in published gameplay.

---

# 23. Minimum viable product

Do not attempt all systems simultaneously.

The first meaningful playable milestone must contain:

- Independent project copy.
- Existing movement mechanics.
- Switchable camera.
- Basic keyboard, touch and controller input.
- One procedurally generated forest biome.
- Central campsite.
- Day/night cycle.
- Health.
- Hunger.
- Stamina.
- Inventory and hotbar.
- Tree chopping.
- Wood gathering.
- Basic food gathering.
- Campfire lighting and fuel.
- One crafting station.
- One melee weapon.
- One hostile animal.
- One supernatural nighttime creature.
- Basic stealth.
- Death and restart.
- Shared gameplay state for multiple Studio test clients.
- Five-night prototype campaign.

Do not introduce advanced biomes, complex classes, monetization, bosses or extensive crafting catalogs before this vertical slice is working.

---

# 24. Implementation reporting

At the end of every phase, provide:

1. Completed functionality.
2. Scripts and assets created.
3. Scripts and assets modified.
4. Existing systems reused.
5. Architecture decisions.
6. Tests actually performed.
7. Test results.
8. Performance observations.
9. Known bugs.
10. Missing assets.
11. Outstanding questions.
12. Recommended next phase.

Mark untested functionality as untested.

If you do not have access to the necessary Studio project, assets, publishing permissions or testing tools, explicitly identify the blocker.

---

# 25. Immediate instructions

BEGIN WITH PHASE 0 ONLY.

Do not implement the full game in a single operation.

First:
S
1. Inspect my existing Roblox project.
2. Identify the current development workflow.
3. Identify all existing movement and camera scripts.
4. Establish a safe independent project copy.
5. Verify existing movement functionality.
6. Identify any compatibility issues.
7. Prepare the implementation checklist.
8. Report the findings.

After Phase 0, present the technical foundation and propose the exact files or Studio objects required for Phase 1.

Do not remove or replace working movement functionality without approval.




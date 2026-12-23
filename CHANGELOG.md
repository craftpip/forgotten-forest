# CHANGELOG.md — The Forgotten Forest

## 2026-12-16 — Phase 10: Food, cooking, farming and fishing (implemented on disk; Studio apply pending)

- Pond: WorldGenerationService carves+fills a seeded pond (55–85 studs from camp, `PondX/Y/Z` attributes, vegetation/landmark avoidance). `FishingService` builds the dock: rod-gated prompt, 3–7 s timed catch revalidated server-side, raw_fish with 10% golden_fish.
- Cooking: cooked_fish and cooked_meat at campfire tier 1, berry-meat stew at cooking-station tier 3; cooked foods restore hunger + heal (UseItem now applies food AND heal). New items: raw_fish, cooked_fish, stew, seeds, fishing_rod, golden_fish.
- Farming: growth stages (hidden→sprout→full via pure `FarmingMath`), Water prompt halves remaining grow time, seeds preferred for planting with berry fallback, harvest returns berries ×3 + 50% seed.
- Headless `phase10_test.lua` + all suites green; place builds. Applying to the open Studio was interrupted when the instance became MCP-unresponsive mid-edit (user Play session untouched, no restart per KI-12) — re-apply/verify when responsive; live checks on next Play.

## 2026-12-16 — Phase 9: Crafting and base building (implemented; live check on next Play)

- `RecipeDefinitions` + `CraftingService`: tier-gated crafting (T1 lit campfire: axe/torch/bandage; T2 bench: spear/bow; T3 cooking station: cooked_meat), server-validated affordability/capacity with atomic deduct+grant; pure `CraftingMath`.
- `BuildingService` + `BuildingDefinitions`: validated placement (distance/ground/overlap/campsite-core/pit protection/affordability) of walls, fences, beds (Rest), storage boxes (deposit/withdraw), farm plots (plant→60 s→harvest), crafting bench, cooking station; dismantle refunds in full. `BuildClient` provides ghost preview (B, [ ], R, F) with BuildMode guards in Inventory/Movement clients.
- Items/systems: torch (server PointLight while selected), bandage healing (`SurvivalService.Heal`, downed players cannot self-heal), spear/bow/cooked_meat definitions (bow/ranged use arrives with its phase). Tiers 4–5 deferred.
- Applied into the already-open Studio Edit DataModel via MCP while the user's Play session ran untouched (KI-12); headless suites ×9 green, place builds. Live crafting/placement verification pending the next Play start.

## 2026-12-16 — Phase 8: Horror and stealth (+ retest fixes)

- `StalkerService`: the Hollow Stalker — original tall pale-masked part build; spawns at nightfall, despawns at dawn; server perception (distance + LOS raycast + Phase 1 movement noise, pure `PerceptionMath`, hearing-gated noise events); Roaming/Observing/Investigating/Stalking/Pursuing/Searching/Repelled states; lit-campfire repulsion; 15-damage attacks routed through the downed flow; unkillable by weapons (stealth/sprint/firelight are the defenses). Publishes per-player `StalkerProximity`.
- `EncounterService` director broadcasts paced atmospheric cues at night (suppressed while pursuing); `HorrorClient` renders cue text + proximity vignette. No audio assets faked (Phase 20).
- Headless-verified (`phase8_test.lua` + all suites, place builds). Retested live at user request: nightfall spawn/dawn despawn cycles and proximity scoring (0.695 at 15.7 studs, matching formula) verified in the open Studio; attack damage observed across encounters (health worn down); campfire-repulsion/encounter-cue captures remained partial (fast-cycle nights expired during test-tool latency). Fixes from retest: encounter director no longer resets its cadence timer every nightfall (cues could never fire under fast cycles); **Phase 7 attack-input bug** — `Enum.KeyCode.MouseButton1` is invalid and errored on input events, now `Enum.UserInputType.MouseButton1` (fixed in file + live Studio copy, click retest clean).

## 2026-12-16 — Phase 7: Wildlife and combat

- `AnimalService`: part-built rabbits (×8), deer (×4), wolves (×3) with Humanoids, spawned 60–280 studs from camp; per-animal AI coroutines (wander with throttled PathfindingService repaths, prey flee, wolf chase + bite damage on cooldown); deaths drop raw_meat pickups and respawn populations after 60 s.
- `CombatService`: server-validated melee (Attack remote/LMB/R2/touch): cooldown, stamina cost, selected-hotbar weapon (starter club granted on join; axe defined), range/cone/line-of-sight target selection via pure `CombatMath`. Dash remains evasion without i-frames.
- Death flow: all player damage routes through `SurvivalService.ApplyDamage` — lethal damage enters downed (Health=1, PlatformStand, revive prompt, MovementClient movement lock + `downed` state), bleed-out (30 s) kills to respawn, teammate revive prompt restores 30 HP with server validation. `SpendStamina` exported for combat.
- Verified live in the already-open Studio (KI-12 respected): 15 animals spawned, club melee killed a rabbit (raw_meat loot dropped, stamina charged), wolf bites downed the player (prompt appeared, state `downed`), bleed-out respawned at camp. Two-player revive not yet run (KI-11).

## 2026-12-16 — Phase 6: Resource gathering and campfire

- `ResourceService`: converts the 40 nearest trees and 20 rocks to harvestable nodes and plants 12 berry bushes (seeded). Validated harvests (alive/distance ≤14/cooldown/capacity pre-check via prompt or HarvestNode remote) grant tree 2 wood+1 stick (3 hits → stump), rock 2 stone (2 hits → rubble), berry 2 (1 hit → picked clean); nodes deplete visually and respawn after 120/180/90 s.
- `CampfireService`: campsite pit with stick-first fueling (stick 12 s / wood 45 s burn), auto-light, flame/light/particle visuals, 1 s burn tick, low-fuel state, atomic upgrades to level 6 (20 wood+10 stone → 100 wood+80 stone+30 stick; radii 30→110 studs). Level persists when the fire dies; protection doesn't. `IsProtected(pos)` query exported for enemy AI. `CampfireClient` shows the low-fuel warning.
- Pure `CampfireMath` + `RunConfig.Resources/Campfire` + `tests/phase6_test.lua`; `InventoryService` gains CanFit/CountItem/RemoveItemById for other services.
- Applied into the already-open Studio via MCP edits (KI-12: no app restart) and verified live: harvest yields + node damage, automated gather loop to exact resources, upgrade 1→2 with exact cost deduction, fuel/light/burn ticks, low-fuel warning visible. Node respawn timers and two-client races not yet observed live.
- `CraftClient` crafting menu (C key / CRAFT touch button, affordability tint) so recipes are player-reachable; applied to the open Studio Edit DataModel likewise.

## 2026-12-16 — Phase 5: Interaction, items and inventory

- Data-driven `ItemDefinitions` (wood/stone/stick/berry/raw_meat with stack limits, food and fuel values) and pure `InventoryMath` (stacking, all-or-nothing removal, capacity pre-checks, snapshot encode/decode) + `tests/phase5_test.lua`. `RunConfig.Inventory`: 5 hotbar + 8 backpack slots, 12-stud server pickup distance.
- `InventoryService` (server): authoritative 13-slot inventories; validated/rate-limited DropItem/UseItem/SelectSlot remotes; snapshot + hotbar attributes; `AddItemForPlayer` all-or-nothing API. Eating restores hunger via new `SurvivalService.AddHunger`.
- `InteractionService` (server): pickup models with ProximityPrompts; atomic validated pickup (rate limit → item/claim checks → alive → server distance → capacity pre-check → claim → grant → destroy). Starter pickups at the campsite (berries, wood, stone) placed by WorldGenerationService; drops spawn into `Workspace/DroppedItems`.
- `InventoryClient`: hotbar from snapshot attribute, Tab backpack panel, 1–5 select / F use / G drop. Hotbar raised above the touch-button cluster (overlap found by screenshot, fixed in file + live Studio edit).
- User-requested regression first: Phases 1–4 re-verified live (spoof/rate-limit sequence, camera/crouch/dash, world validation, clock sweep + exact hunger rate) before Phase 5 checks. Studio verified far-spoof pickup rejection, near pickup, eat (+25 hunger), drop, invalid-remote rejection, selection highlight. Simultaneous two-client pickup race still unrun (KI-11) — atomicity is by synchronous claim + capacity pre-check in code.
- **Studio workflow constraint (user): never restart/kill the Studio app** — use the open instance via MCP; apply script edits in the open DataModel and sync to `src/` (KI-12).

## 2026-12-16 — Phase 4: Day/night cycle and survival mechanics

- **TimeService (server)** publishes authoritative phase timing on the GameRun folder (`PhaseStart/EndServerTime`, `PhaseDurationSeconds`, `SunsetWarning`), honouring live `DevCycleScale`. **TimeClient (client)** computes phase progress from `workspace:GetServerTimeNow()` via the pure `DayCycle` module and drives ClockTime/Brightness/Ambient/Fog/Atmosphere locally, plus a sunset warning label. Fixed daytime lighting removed from WorldGenerationService (objects only); night fog colour/density tuned after first capture (dark fog, no white horizon band).
- **SurvivalService (server)**: per-player hunger (100 → 0 over ~600 s, then starvation damage), stamina mirror from movement states (sprint drain, dash-entry cost, regen, exhaustion lockout — same rates as client), fall damage from Heartbeat-sampled peak downward speed (safe ≤40 studs/s, 0.35/speed over, cap 60). Published as Player attributes (`Hunger`, `Stamina`, `Exhausted`, `Starving`, `Health`); cleaned up on leave. Pure `SurvivalMath` shared logic + `RunConfig.Survival`.
- **HUD**: hunger bar added under stamina; stamina bar now reads the server attribute (local prediction as fallback). Sprint/dash *gating* still uses client-predicted stamina at identical rates — full server gating migration deferred (KI-04).
- Verified: `phase4_test.lua` headless (38 checks); Studio fast-cycle (all phases, clock sweep 0.01→23.65, warning visible), exact hunger drain rate across timed samples, server stamina drain/regen under sprint/rest, fall damage (including lethal), night fog colours, clean console. Starvation-to-zero soak not run in-engine (600 s; logic headless-covered).

## 2026-12-16 — Phase 3: Procedural world generation

- Added `WorldGenerationService` (server): per-run seed (random, or `ReplicatedStorage.DevSettings.WorldSeedOverride` set in Edit for deterministic test worlds), `GeneratorVersion` stamped with the seed. 1024×1024 seeded terrain (`math.noise(x,z,seed)`, 8-stud columns, 16,384 fills, yielded chunks), flat campsite clearing (r≤26, blend→38), mountain rim beyond 420 studs.
- Campsite: starter cabin, unlit fire pit (Phase 6 lights it), starter crates. Landmarks: 5 POIs (2 ruined cabins, abandoned camp, watchtower, supply cache) placed in the 110–420 ring with slope/separation checks. Vegetation from per-chunk deterministic RNG streams (`WorldGen.chunkStreamSeed`): ~610 trees, ~190 rocks, ~320 bushes per world observed.
- Validation published on `Workspace.GeneratedWorld` attributes (`Ready`, `ValidationPassed`, `WorldSeed`, `GeneratorVersion`, POI/tree counts, campsite-flat and starter-tree checks). `GameRunService` world-ready signal moved from the old `Forest` folder to `GeneratedWorld.Ready` (180 s timeout).
- Pure `Shared/Utilities/WorldGen` (stream seeds, campsite blend, placement helpers) + `RunConfig.WorldGen` + `tests/worldgen_test.lua`.
- **Retired `MapSetup`** and with it the climb tower, checkpoints, kill pads, height scoreboard and the fixed 340×340 world (KI-07; recoverable from git history and the untouched source project). Spawn/underlay styling and daytime lighting moved into WorldGenerationService (fixed lighting until Phase 4).
- Verified in Studio: same seed (424242) twice → identical landmark positions and tree count; random seeds → different layouts; validation passes; run reaches Daytime on the new world; console clean. 100-seed harness and mobile perf measurement remain pending (Phase 21/22).

## 2026-12-16 — Phase 2: Movement, camera, cross-platform controls (user decisions)

- **Dash replaces slide (user decision):** removed the sprint-slide entirely — `C` key, hip-drop, slide pose, dust particles, gait fade. New upright dash on `Q` / gamepad R1 / touch DASH: while moving (walk or sprint), grounded, not crouched, stamina ≥ 25; speed 45 → 16 over 0.45 s, 0.6 s post-dash cooldown, jump disabled during burst, gait 1.9×, FOV +18. RunConfig noise key and server state renamed `slide` → `dash` (server now rejects `slide` reports).
- **Sprint-crouch rule confirmed (user decision):** sprinting (and dashing) while crouched remains impossible — crouch always wins (speed 8).
- **Camera toggle:** `V` / gamepad D-pad Up / touch CAMERA switches the generic default camera between Classic (third-person) and LockFirstPerson. Verified live in Studio.
- **Touch buttons:** DASH (momentary), CROUCH/SPRINT (toggles with green tint), CAMERA — bottom-right of MovementHUD. Gamepad bindings added in code (R1 dash, B crouch, L3 sprint). Touch DASH verified via synthetic click in Studio; real touch/gamepad hardware still untested (KI-05).
- **Input direction decided:** keep `UserInputService` polling + generic standard bindings for now. Input Action System, Character Controller Library and Server Authority were explained to the user and deferred (see ARCHITECTURE §5) — revisit when gameplay is stable or exploit/device pressure demands.
- Tests: headless suite rewritten for dash (scenarios 4–6) + camera/button checks, all passing; Phase 1 suite updated for `dash` noise; Studio verified Q-dash and touch-dash bursts (43.9 sampled, JumpPower 0, server saw `dash`), camera toggle, crouch-suppresses-sprint, airborne dash refusal, clean console.

## 2026-12-16 — Phase 1: Technical architecture

- Added `src/Shared/Config/RunConfig.lua` (ReplicatedStorage.Shared.Config): cycle lengths 180/15/90/15, campaign shape (base 1, +1/rescue, +1/bed tier, max 9, target 99), max players 5, movement-noise table (crouch 0.25 / walk 1 / sprint 2 / slide 3), remote names + movement-report min interval. Mirrors BALANCING.md; headless-tested.
- Added pure shared utilities `Validate` (finite-number/string/allowlist checks; NaN/inf/type rejection) and `RunStateMachine` (legal-transition table, double-fire guard) with `tests/phase1_test.lua` (43 checks, lua5.4).
- Added `ServerBootstrap.server.lua`: ensures `ReplicatedStorage.Remotes.MovementState`, starts services in order. `MapSetup` untouched.
- Added `MovementStateService`: validates + rate-limits (0.05 s/player) client movement-state reports, derives noise server-side, publishes `MovementState`/`MovementNoise` Player attributes, cleans up on leave. Spoof/rate-limit behaviour verified in Studio.
- Added `GameRunService`: authoritative run state machine (Initializing → GeneratingWorld → WaitingForPlayers → Daytime/Sunset/Nighttime/Dawn → NextDay loop), publishes `State`/`PhysicalNight`/`CampaignDay`/`DevCycleScale` on the ReplicatedStorage `GameRun` folder; world-ready waits for MapSetup's Forest (30 s fallback). `CampaignDay` advancement is Phase 16 (stays 1 for now).
- `MovementClient`: added publish-only movement-state adapter (state string on change, 0.5 s resend, pcall-guarded, no-op until remote resolves). Behaviour unchanged; existing headless suite passes verbatim.
- `build.py`: generalized to embed all Phase 1 modules/services + pre-create the MovementState RemoteEvent; existing scripts keep original names/places.
- Verified: both headless suites pass; Studio playtest (bootstrap print only, Daytime reached, movement attributes replicate, invalid fires dropped, back-to-back reports rate-limited, DevCycleScale 0.01 fast-cycles nights). True 2-client session not yet run (KI-11).

## 2026-12-16 — Phase 0: Project initialization and inspection

- Created this independent project as a copy of `/home/boniface/Documents/roblox-games/sprint-slide/` (read-only reference; verified unchanged after all work — SHA-256 identical for all files, original git tree clean).
- Copied verbatim: `src/MovementClient.client.lua`, `src/MapSetup.server.lua`, `tests/logic_test.lua`, `.gitignore`.
- Copied with changes: `build.py` (output renamed `SprintSlide.rbxlx` → `ForgottenForest.rbxlx` for independence; added the XML well-formedness assert the source docs described but the code lacked — generated place file is byte-identical to the original artifact, SHA-256 `c8fe39b2…`).
- Copied as reference: source `AGENTS.md` → `reference/sprint-slide-AGENTS.md` (destination `AGENTS.md`, `MASTER_PLAN.md`, `BALANCING.md` untouched).
- Excluded deliberately: source `.git/` history and `origin` remote (new local repo instead, so this game can never push to the sprint-slide repo), `SprintSlide.rbxlx.lock`, generated-cache files, and the source `skills/` library (not a build/runtime dependency; skills are provided globally in this environment).
- Confirmed no shared identifiers to isolate: no PlaceId/UniverseId (local file only, `persistedToCloud: false`), no DataStore/Messaging namespaces, no remotes, no external asset IDs, no absolute paths or symlinks into the original project.
- Verified: headless movement suite `ALL CHECKS PASSED`; `python3 build.py` succeeds; Roblox Studio (Vinegar) opens and plays the copy with zero console errors — walk/sprint/crouch sampled live in-engine, slide sequence executed (mid-slide states covered by headless suite).
- Added project documentation: `PROGRESS.md`, `ARCHITECTURE.md`, `KNOWN_ISSUES.md`, `TEST_PLAN.md`, `IMPLEMENTATION_PLAN.md` (phase checklist), and this changelog.
- Established a clean git baseline (initial commit, no remote).

No gameplay code was changed in Phase 0. No survival systems implemented (Phase 1+).

## 2026-12-16 — Phases 11–17 + 20/21-lite: exploration through classes (disk-implemented)

- **11 Exploration:** zone materials by distance, weighted loot containers at POIs (dawn respawn) + discovery attributes, schematic map + compass client.
- **12 Rescues:** four guarded survivors at landmarks; bandage stabilization, pathfinding escort to campfire increments `RescuedSurvivors`; objective banner client. AnimalService gains SpawnAnimalAt + wolf aggro-range gate.
- **13 Raids/dungeon/boss:** sunset-warned bandit raids (players/structures, structure health), sealed bunker dungeon with Corrupted Alpha boss (telegraphed slam) and guaranteed loot.
- **14 Weather/events:** daily weighted weather driving client fog/rain and campfire burn multipliers; parachute supply drops become loot containers.
- **15 Trading/companions:** campfire wanderer with daily-reset validated trades; rabbit taming (berry, follow/stay, catch-up teleport, no meat from companions).
- **16 Campaign:** advance formula (1 + rescues + bed tiers, cap 9) applied per completed night in GameRunService, difficulty bands, Victory → Endless Mode, optional hardcore durations.
- **17 Classes:** nine classes with starter kits, session XP/levels, and passive hooks in their owning services.
- **20-lite/21-lite:** settings client (mouse sensitivity, reduced-effects honored by HorrorClient) and performance budgets in config.
- Each phase committed/pushed separately with headless tests (suites ×18 total green). **Studio application/live verification for Phases 10–17/20 pending** — open instance MCP-unresponsive since Phase 10 application; no restart performed (KI-12).

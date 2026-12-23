# PROGRESS.md — The Forgotten Forest

Last updated: 2026-12-16 (Phases 11-17 + 20/21-lite implemented on disk; Studio application/live checks pending responsiveness)

Status legend: `[ ]` Not started · `[~]` In progress · `[x]` Implemented and verified · `[!]` Blocked

## Current phase

**Phases 11–17 implemented on disk** (exploration/map/loot, rescues, raids/dungeon/boss, weather/events, merchant/companions, 99-night campaign logic, classes) **+ Phase 20-lite settings & Phase 21 budgets**. All headless-verified (18 suites), each phase committed + pushed separately. **Studio application/live verification for Phases 10–17 is pending** — the open instance became MCP-unresponsive during Phase 10 application and has not recovered; per KI-12 the agent does not restart it. Phases 18 (lobby/teleport), 19 (DataStore persistence), 22 (release) require user authorization/publishing and are blocked.

## Completed phases

- [~] **Phases 11–17 + 20/21-lite (disk-implemented; Studio apply/live pending responsiveness)**
  - **11 Exploration:** zone materials by distance (pure `zoneForDistance`), `LootService` POI crates (guaranteed+weighted rolls, dawn respawn) + POI discovery attrs, `MapClient` schematic map (player/camp/discovered markers) + compass.
  - **12 Rescues:** `QuestService` — 4 named survivors at landmarks, 2 wolf guards each (AnimalService aggro-range fix + SpawnAnimalAt), bandage stabilization, pathfinding escort, campfire delivery increments `RescuedSurvivors`; `QuestClient` objective banner.
  - **13 Raids/dungeon/boss:** `RaidService` sunset-warned night bandit raids vs players/structures (structure health in BuildingDefinitions + `DamageStructure`); `DungeonService` sealed bunker (hatch/lab prompts, loot cache) + Corrupted Alpha boss (bite + telegraphed slam, dawn reset).
  - **14 Weather/events:** `WeatherService` daily weighted weather (GameRun attrs), campfire burn multipliers (rain 1.5×/storm 2×), parachute supply drops landing as loot containers; `WeatherClient` rain particles + fog caps.
  - **15 Trading/companions:** `MerchantService` wanderer (daily-reset trades validated server-side) + `MerchantClient` menu; rabbit taming (berry, Follow/Stay, teleport catch-up, Beastmaster limit 2), companions drop no meat.
  - **16 Campaign:** pure `CampaignMath` (advance 1+rescues+beds cap 9, bands, victory ≥99) wired into GameRunService (live RescuedSurvivors/bed counts, Victory→Endless with counter, EndingType, optional HardcoreEnabled duration modifiers).
  - **17 Classes:** 9 classes (`ClassDefinitions`), one-time `SelectClass` with starter kits, session XP/levels (`ClassService`/`ClassMath`), passive hooks in owning services (lumberjack/scout/hunter/medic/engineer/farmer/beastmaster/defender), `ClassClient` menu.
  - **20-lite/21-lite:** `SettingsClient` (mouse sensitivity, reduced-effects honored by HorrorClient), `RunConfig.Performance` budgets. Full audio/art/device profiling remain.
  - Each phase: separate git commit + push, headless suite per phase (phase11–17/20 tests), place builds. **No Studio live verification yet for 10–17/20** (instance unresponsive; KI-12).
- [~] **Phase 10 — Food, cooking, farming and fishing** (implemented on disk; Studio apply/live pending responsiveness)
  - Pond carved/filled by WorldGenerationService (seeded ring 55–85 studs, `PondX/Y/Z` attrs, vegetation/landmark avoidance); `FishingService` dock prompt: fishing rod required, 3–7 s timed catch revalidated server-side (alive/distance/rod/capacity), raw_fish + 10% golden_fish.
  - Cooking: cooked_fish + cooked_meat at campfire tier 1, stew at cooking station tier 3; cooked foods restore hunger + small heal (UseItem applies food AND heal).
  - Farming: growth stages (hidden→sprout→full) via pure `FarmingMath`, Water prompt halves remaining grow time, seeds preferred for planting (berries fallback), harvest yields berries ×3 + 50% seed return.
  - Headless: `phase10_test.lua` + all 9 prior suites green; place builds. Studio Edit application was interrupted when the open instance became MCP-unresponsive mid-edit (user Play session untouched; WorldGen pond edit may be partially applied there — verify/retry when responsive, no restart per KI-12).
- [~] **Phase 9 — Crafting and base building** (implemented; live verification next Play session)
  - `RecipeDefinitions` (axe/torch/bandage T1 at lit campfire; spear/bow T2 bench; cooked_meat T3 cooking station) + `CraftingService` (tier/affordability/capacity validated, atomic deduct+grant) + pure `CraftingMath`, headless-tested.
  - `BuildingService`: ghost-preview placement requests validated server-side (distance, ground raycast, overlap, campsite/pit protection, affordability, rate limit); structures wall/fence/bed/storage/farm/bench/cooking station with prompts (Rest, Deposit/Withdraw, Plant/Harvest 60 s growth, Dismantle full refund). `BuildClient` (B mode, [ ] cycle, R rotate, F place) with BuildMode guards silencing F-use/attacks while building.
  - Items: torch (server PointLight while selected), bandage (heal via `SurvivalService.Heal`), spear/bow/cooked_meat defined. Tiers 4–5 recipes/structures deferred to their content phases.
  - Applied into the already-open Studio Edit DataModel via MCP while the user's Play session kept running untouched (verified still in Play afterwards). `CraftClient` adds the C-key/touch crafting menu (affordability tint from inventory snapshot; server still gates tier/materials).
- [x] **Phase 8 — Intense horror and stealth**
- [~] **Phase 8 — Intense horror and stealth** (implemented; live Studio verification pending)
  - `StalkerService`: original part-built Hollow Stalker (tall dark figure, pale mask), spawns at nightfall 110–180 studs out, despawns at dawn. Server perception per player (distance + LOS raycast + movement-noise from Phase 1 adapter, scored by pure `PerceptionMath`; noise events from sprint/dash within hearing radius). States Dormant/Roaming/Observing/Investigating/Stalking/Pursuing/Searching/Repelled per plan §8.2; lit campfire repels pursuit (`CampfireService.IsProtected` + live radius); attacks via `SurvivalService.ApplyDamage` (15 dmg, 2 s cooldown; downed flow applies). Weapons cannot target it (CombatService is animal-only) — escapes are stealth/sprint/firelight. Per-player `StalkerProximity` attribute published.
  - `EncounterService`: night director broadcasting atmospheric cues (EncounterText/Stamp on GameRun) every 45–75 s, suppressed during Pursuing; `HorrorClient` shows cues 6 s and drives a proximity vignette. No audio assets faked (Phase 20).
  - Verified headless only (`phase8_test.lua` + all suites green, place builds). **Not yet Studio-verified:** spawn/despawn timing, perception behaviour, attack/repel paths, client vignette/cues — requires the user to reopen Studio (KI-12: agent must not relaunch it).
- [x] **Phase 7 — Wildlife and combat**
- [x] **Phase 7 — Wildlife and combat**
  - `AnimalService`: low-poly rabbit (×8, prey), deer (×4, prey), wolf (×3, hunter) part assemblies with Humanoids, spawned 60–280 studs from camp; per-animal coroutines (wander via throttled PathfindingService, flee on proximity/damage, wolf chase + 8-dmg bite on 1.2 s cooldown); deaths drop raw_meat pickups and schedule 60 s respawns.
  - `CombatService`: validated melee swings (Attack remote / LMB / R2 / touch ATTACK): cooldown 0.5 s, stamina cost via `SurvivalService.SpendStamina`, selected-hotbar weapon (starter **club** granted on join; axe defined for Phase 9), range+cone+LOS target pick via pure `CombatMath`. No i-frames on dash.
  - Death flow in `SurvivalService`: ALL player damage routes through `ApplyDamage` — lethal hits enter **downed** (Health=1, PlatformStand, revive prompt, 30 s bleed-out → death/respawn); teammate prompt revive restores 30 HP (server-validated distance/alive/not-self). `MovementClient` locks movement while downed and publishes `downed` state (noise 0).
  - Applied into the already-open Studio via MCP (KI-12 respected) and verified live; see Phase 7 results table.
- [x] **Phase 6 — Resource gathering and campfire**
- [x] **Phase 6 — Resource gathering and campfire**
  - `ResourceService`: converts up to 40 nearest trees + 20 rocks to nodes and plants 12 berry bushes (seeded); validated harvests (distance ≤14, alive, cooldown, capacity pre-check) grant yields (tree: 2 wood+1 stick ×3 hits → stump; rock: 2 stone ×2; berry: 2 ×1), depletion visuals + timed respawn (120/180/90 s). Prompt + HarvestNode remote share one handler.
  - `CampfireService`: owns the campsite pit — stick-first fueling (12 s stick / 45 s wood, capacity scales by level), auto-light on fuel, 1 s burn tick, flame/light/particles, upgrade prompt+remote with atomic inventory costs (levels 1–6, radii 30→110), `IsProtected` query for enemy AI, attributes (FuelSeconds/Level/Lit/ProtectionRadius/LowFuel). Level persists when fire dies; protection doesn't.
  - `CampfireClient`: low-fuel warning label from pit attributes. Pure `CampfireMath` + config + `tests/phase6_test.lua`.
  - Applied to the already-open Studio via MCP script edits (no restart/reload, per KI-12) and verified live; `src/` + built place file kept in sync.
- [x] **Phase 5 — Interaction, items and inventory**
- [x] **Phase 5 — Interaction, items and inventory**
  - Data-driven `ItemDefinitions` (wood/stone/stick/berry/raw_meat; food + fuel values ready for Phases 6/10) and pure `InventoryMath` (stacking, capacity pre-checks, atomic removal, snapshot encode/decode), headless-tested (`tests/phase5_test.lua`).
  - `InventoryService` (server): 13 slots (5 hotbar + 8 backpack), validated/rate-limited DropItem/UseItem/SelectSlot remotes, snapshot attribute publishing, `AddItemForPlayer` all-or-nothing API. Eating restores hunger via `SurvivalService.AddHunger`.
  - `InteractionService` (server): pickup models + ProximityPrompts, atomic claim (flag → capacity pre-check → grant → destroy), server distance validation (≤12 studs) — forged/far pickups rejected. Starter pickups at the campsite (berries ×2 spots, wood, stone) via WorldGenerationService.
  - `InventoryClient`: hotbar UI from snapshot attribute, Tab backpack panel, 1–5 select, F use/eat, G drop. (Hotbar raised above touch cluster after overlap found in screenshot; fixed in file + live Studio edit.)
  - **User environmental constraint (recorded as KI-12): never restart/kill the Studio app** — work through the already-open instance via MCP; edit scripts in the open DataModel and sync to `src/` instead of relaunch/rebuild cycles.
- [x] **Phase 4 — Day/night cycle and survival mechanics**
- [x] **Phase 4 — Day/night cycle and survival mechanics**
  - `TimeService` (server) publishes authoritative phase timing (`PhaseStart/EndServerTime`, `PhaseDurationSeconds`, `SunsetWarning`) on the GameRun folder, honouring live `DevCycleScale`. `TimeClient` (client) computes progress from `GetServerTimeNow()`, maps via pure `DayCycle`, and drives Lighting/Atmosphere/Fog locally + sunset warning label. Fixed ClockTime 13.5 removed from WorldGenerationService.
  - `SurvivalService` (server): per-player hunger (drains 100/600 s), stamina mirror from movement states (sprint drain, dash-entry cost, regen, exhaustion), starvation damage, fall damage (Heartbeat peak-speed sampling, safe ≤40 studs/s, cap 60), all published as Player attributes (`Hunger`, `Stamina`, `Exhausted`, `Starving`, `Health`). Pure `SurvivalMath`/`DayCycle` + `RunConfig.Survival`, headless-tested (`tests/phase4_test.lua`).
  - HUD: hunger bar added; stamina bar now reads the server attribute (local prediction fallback).
  - Caveat: sprint/dash *gating* still uses the client's predicted stamina (same rates); server stamina is the authoritative record for survival/HUD. Full gating migration is later-phase work (KI-04).
- [x] **Phase 3 — Procedural world generation**
  - `WorldGenerationService`: per-run seed (random or `DevSettings.WorldSeedOverride`), `GeneratorVersion=1` stored with seed; separate deterministic RNG streams via `WorldGen.chunkStreamSeed(seed, chunkX, chunkZ, stream)`; pure `Shared/Utilities/WorldGen` headless-tested (`tests/worldgen_test.lua`).
  - 1024×1024 terrain (STEP 8, seeded `math.noise`, flat campsite r≤26 blend→38, rim beyond 420), chunked with yields; campsite (starter cabin, unlit fire pit, crates); 5 landmark POIs in the 110–420 ring (ruined cabins, camp, watchtower, cache) with slope/separation checks; per-chunk vegetation (~610 trees/190 rocks/320 bushes observed); validation attributes (`ValidationPassed`, counts) on `GeneratedWorld`; `Ready` attribute is the new `GameRunService` signal.
  - Retired `MapSetup` + climb tower + height scoreboard (KI-07; recoverable from git/original).
  - Verified in Studio: same seed twice → identical landmark positions/tree count; random seeds → different layouts; validation passes; GameRun reaches Daytime. 100-seed harness + mobile perf still pending.
- [x] **Phase 2 — Movement, camera and cross-platform controls** (user decisions 2026-12-16)
  - Dash replaces slide entirely (KI-01): upright burst 45→16 over 0.45 s on `Q`/R1/touch-DASH, walk-or-sprint, grounded, not crouched, cost 25, cooldown 0.6 s, jump disabled mid-burst. Slide pose/dust/hip-drop/`C` binding removed; server noise/state renamed `slide`→`dash`.
  - Sprint-while-crouched refused (KI-02 confirmed as design; dash while crouched also refused).
  - Camera toggle on the generic default camera: `V` / D-pad Up / touch CAMERA switches Classic ↔ LockFirstPerson (verified live in Studio).
  - Touch buttons DASH/CROUCH/SPRINT/CAMERA (toggles with tint) + gamepad bindings (R1/B/L3/D-pad Up) in code. Touch DASH verified by synthetic click; **real touch/gamepad hardware untested**; 2-client session (KI-11) still not run.
- [x] **Phase 1 — Technical architecture**
  - `Shared/Config/RunConfig` mirrors BALANCING.md (cycle 180/15/90/15, campaign shape, max players 5, movement-noise table, remote names/min interval). `Shared/Utilities/Validate` + `RunStateMachine` are pure modules, headless-tested (`tests/phase1_test.lua`, 43 checks).
  - `ServerBootstrap` ensures `Remotes.MovementState`, starts `MovementStateService` (validates type + allowlist, 0.05 s per-player rate limit, derives noise server-side, publishes `MovementState`/`MovementNoise` player attributes, cleans up on PlayerRemoving) and `GameRunService` (authoritative run state machine publishing `State`/`PhysicalNight`/`CampaignDay` on the ReplicatedStorage `GameRun` folder; `DevCycleScale` attribute for fast test cycles).
  - `MovementClient` gained a guarded publish-only adapter (state strings on change + 0.5 s resend; no-op until the remote resolves; movement behaviour unchanged — existing 8-scenario suite still passes verbatim).
  - `build.py` generalized to embed the new modules/services/remote.
  - Verified in Studio (see Test results). One Phase 1 acceptance item is partial: a true multi-client session was not run (MCP playtest is single-client); server↔client replication and spoof/rate-limit rejection were verified directly. Tracked as KI-11.
- [x] **Phase 0 — Duplicate and inspect the existing game**
  - Read `AGENTS.md`, `MASTER_PLAN.md` (2095 lines, complete) and `BALANCING.md` in the destination.
  - Inspected the original project at `/home/boniface/Documents/roblox-games/sprint-slide/` read-only (structure, all source, build, tests, git history, assets).
  - Copied necessary files into this directory (see ARCHITECTURE.md for the exact list and exclusions). Destination spec files (`AGENTS.md`, `MASTER_PLAN.md`, `BALANCING.md`) preserved byte-identical.
  - Verified the original project is unchanged (SHA-256 of all 55 non-git files identical before/after; original `git status` clean).
  - Established an independent local git repository with a clean baseline commit (no remote inherited — the original's `origin` pointed at the sprint-slide repo and was deliberately not copied).
  - Verified the copied project builds (`python3 build.py` → `ForgottenForest.rbxlx`, byte-identical XML to the original artifact), passes the headless movement test suite, and plays in Roblox Studio (Vinegar Flatpak) with no console errors.

## Completed features (inherited from source project, verified in this copy)

- [x] Walking (WalkSpeed 16) — headless test + Studio playtest
- [x] Jumping (JumpPower 58, `UseJumpPower`) — JumpPower verified headless + Studio; airborne capture inconclusive in Studio due to input-tool latency (see KNOWN_ISSUES.md KI-06)
- [x] Sprinting (Shift, WalkSpeed 34, stamina drain/regen/exhaustion) — headless test + Studio (WalkSpeed 34 and FOV 78 sampled while held)
- [x] Crouching (Ctrl or X, WalkSpeed 8, HipHeight −0.83, camera drop) — headless test + Studio (WalkSpeed 8, HipHeight 1.168, CameraOffset −0.6 sampled while held; rig uses AnimationConstraint joints)
- [x] Sprint-slide ("dash" in master-plan terms): `C` while sprinting, 34 → 14 over 0.8 s, cost 25 stamina, 0.6 s cooldown after slide — headless test (all mid-slide states); Studio sequence executed and clean recovery sampled, transient mid-slide capture missed due to tool latency
- [x] Procedural-ish runtime world: noise terrain (340×340), forest (trees/rocks/bushes), climb tower, height scoreboard — Studio playtest (Forest folder generated; HUD and stamina bar rendered)
- [x] Footstep audio synced to foot contact, gait animation weighting, procedural slide/crouch poses (R15, both joint types in code) — headless test covers Motor6D path; Studio rig exercised the AnimationConstraint path

## Features in progress

- None. Phase 9 implemented; Phase 10 not started.

## Pending features

All of Phases 1–22 in MASTER_PLAN.md. See IMPLEMENTATION_PLAN.md for the full checklist with dependencies. Next: Phase 1.

## Blocked features

- None blocking Phase 8. Open test debt: two-player revive + simultaneous pickup/harvest races (KI-11 — downed/bleed-out verified solo; revive prompt exists but needs a second client), real touch/gamepad hardware (KI-05), 100-seed harness + mobile perf (Phases 21/22), starvation soak, node-respawn visual soak.
- Note: live multiplayer teleport/lobby testing (Phase 18) and any publishing require a separately authorized published experience — not a Phase 0/1 blocker.

## Test results (Phase 0)

| Test | Method | Result |
|---|---|---|
| Headless movement logic (8 scenarios, `tests/logic_test.lua`) | `lua5.4 tests/logic_test.lua` in this copy | **ALL CHECKS PASSED** (exit 0) |
| Build | `python3 build.py` | Wrote `ForgottenForest.rbxlx` (41,945 bytes); XML parses; output byte-identical to original `SprintSlide.rbxlx` (SHA-256 `c8fe39b2…`) |
| Studio Edit open | Vinegar Flatpak + Studio MCP | Place opened from local file (`persistedToCloud: false`, no place/universe ID); `MapSetup` script and spawn/underlay parts present |
| Studio Play (world gen, HUD) | MCP playtest + screenshot | Character spawned (WalkSpeed 16, JumpPower 58, Health 100); terrain/forest/tower generated; `MovementHUD` present; console output empty (no errors) |
| Studio walk | Synthetic `W` hold via MCP keyboard input | Moved z 0 → −19.17 in ≈1.2 s at WalkSpeed 16; `FloorMaterial = Grass` beyond spawn box |
| Studio sprint | `Shift`+`W` held, sampled live | WalkSpeed 34, camera FOV 78 |
| Studio crouch | `X` held, sampled live | WalkSpeed 8, HipHeight 1.168 (base 2 − 0.83), CameraOffset.Y −0.6, JumpPower 58 retained |
| Studio slide | `Shift`+`W` then `C` (same technique as human play) | Sequence executed; after slide end JumpPower/HipHeight restored (58 / ≈2.0). Mid-slide transient not captured (tool latency > 0.8 s window) — covered rigorously by headless test |
| Studio jump | Space press via MCP | Inconclusive sample (landed before read, velY 0, FloorMaterial Grass). JumpPower=58 verified at spawn in both test methods |
| Original project integrity | SHA-256 snapshot before/after + `git -C sprint-slide status` | Unchanged (55 files identical, git clean) |

Distinguish clearly: headless = static/logic verification against a mocked Roblox API; Studio = actual engine playtest of this copy. Touch/gamepad movement has **not** been tested on real devices (see TEST_PLAN.md).

### Phase 1 results (2026-12-16)

| Test | Method | Result |
|---|---|---|
| Phase 1 headless (`tests/phase1_test.lua`) | `lua5.4 tests/phase1_test.lua` | **ALL CHECKS PASSED** (43 checks: config==BALANCING, Validate incl. NaN/inf/type rejection, state machine incl. illegal/skipped/self transitions) |
| Movement regression | `lua5.4 tests/logic_test.lua` (unchanged) | **ALL CHECKS PASSED** with adapter added |
| Build | `python3 build.py` | All 8 sources embedded verbatim; XML parses |
| Studio Edit tree | MCP | Shared/Config/Utilities, Remotes.MovementState, Services/*, ServerBootstrap present |
| Studio Play: bootstrap + run state | MCP playtest | Console: only `[ForgottenForest] ServerBootstrap ready…`; `GameRun.State=Daytime` after world+player wait, PhysicalNight 0, CampaignDay 1 |
| Movement replication | Keyboard holds, attributes sampled on client **and** server | idle/0 at spawn; walk/1 and airborne/1 while moving; crouch/0.25 (WalkSpeed 8, HipHeight 1.168) — server-derived noise |
| Spoof rejection | Client fired `MovementState` with `"flying"`, `12345`, table, `true` | All dropped silently; server attribute unchanged by invalid fires (a following valid `"sprint"` fire with extra args was accepted as sprint/2 — extra args ignored, noise not client-trusted) |
| Rate limit | Back-to-back valid `walk` then `crouch` fires | Server kept `walk`/1 — instant second report dropped (<0.05 s) |
| Dev fast cycle | Server set `GameRun.DevCycleScale=0.01` | ~4 physical nights completed in seconds (Nighttime reached, PhysicalNight incremented, CampaignDay still 1 by design — Phase 16 owns advancement); no illegal-transition warnings |
| Final-build sanity (after adapter resend tweak + rebuild) | Fresh Studio playtest | Daytime, crouch/0.25 sampled live; console clean |
| Multi-client (2-player) session | — | **Not run** — MCP playtest is single-client. Replication verified client↔server directly instead (KI-11) |

### Phase 2 results (2026-12-16)

| Test | Method | Result |
|---|---|---|
| Headless dash suite (updated scenarios 4–7 + buttons/camera checks) | `lua5.4 tests/logic_test.lua` | **ALL CHECKS PASSED** (dash 45 burst/decay, upright/no dust, C dead, stationary no-op, walk-dash works, no dash/sprint while crouched, V camera toggle both ways, 4 touch buttons exist) |
| Phase 1 suite (noise `slide`→`dash`) | `lua5.4 tests/phase1_test.lua` | **ALL CHECKS PASSED** |
| Studio Q-dash (grounded, sampler thread) | Real key input + client sampler | `max=43.9 minJump=0 sawDash=true` — burst sampled mid-dash, server attribute `dash` seen |
| Studio touch DASH button | Synthetic mouse click on `DashButton` + sampler | `max=43.9 minJump=0 sawDash=true` |
| Studio camera toggle | `V` key press | `CameraMode Classic → LockFirstPerson` sampled live; toggled back |
| Studio crouch+shift | `X`+Shift+W held | `crouch`/0.25, WalkSpeed 8, HipHeight 1.168 — sprint refused |
| Studio dash gating | `Q` while airborne downhill | Correctly refused (grounded-only); sprint FOV 78 sampled |
| Screenshot | MCP capture | Updated HUD (`Q dash`, `V camera`) + CAMERA/SPRINT/CROUCH/DASH buttons rendered |
| Console | MCP | Only bootstrap line; no errors |
| Real touchscreen / gamepad hardware | — | **Not tested** — bindings implemented in code, no device test yet (KI-05) |

### Phase 3 results (2026-12-16)

| Test | Method | Result |
|---|---|---|
| Headless WorldGen (`tests/worldgen_test.lua`) | `lua5.4 tests/worldgen_test.lua` | **ALL CHECKS PASSED** (stream-seed determinism/separation/uniqueness over 64 chunks, campsite blend flat/smooth/monotonic, placement helpers, config shape) |
| Regression suites | both Phase 1/2 suites | **ALL CHECKS PASSED** |
| Studio Run A (override 424242) | Set `DevSettings.WorldSeedOverride` in Edit, Play | Ready <30 s; `seed=424242 gen=1 valid=true pois=5 trees=609 rocks=191 bushes=317 cols=16384 flat=true starter=63`; landmarks AbandonedCamp2@-63,0,113 / RuinedCabin1@-234,4,32 / RuinedCabin5@-122,5,-312 / SupplyCache4@47,3,-280 / Watchtower3@-274,6,-64 |
| Studio Run B (same override, rebuilt file) | Play again | **Identical** landmark position string + tree count 609 — same-seed reproducibility in-engine |
| Studio Run C/D (override cleared) | Random seeds | seed=665559110 trees=624 valid=true; seed=145956749 trees=619 valid=true, landmarks at entirely different positions — different seeds differ |
| GameRun integration | Attributes after Ready | `State=Daytime` reached, character spawned/moving on new world; console shows only bootstrap + WorldGen ready lines |
| Screenshot | MCP capture at campsite | Starter cabin (ridge fixed after first capture), tents/fire-pit area, forest world, HUD + touch buttons |
| 100-seed automated harness / mobile perf | — | **Not run** — Phase 22 / Phase 21 items (generation is ~<30 s in Studio; no device measurement yet) |

### Phase 4 results (2026-12-16)

| Test | Method | Result |
|---|---|---|
| Headless (`tests/phase4_test.lua`) | `lua5.4 tests/phase4_test.lua` | **ALL CHECKS PASSED** (38 checks: clock mapping incl. midnight wrap, daylight/sunset factors, progress clamping, hunger drain/floor, stamina drain/regen/dash-cost/exhaustion, fall damage curve/cap) |
| Regression suites (logic/phase1/worldgen) | lua5.4 | **ALL CHECKS PASSED** (HUD attribute fallback keeps mock green) |
| Studio fast cycle (DevCycleScale 0.02) | Server set scale; client sampler loop 9 s | All 4 states seen; ClockTime swept 0.01→23.65; night brightness floor 0.55; sunset warning became visible; phase end recomputed 180→3.6 s on scale change |
| Studio hunger rate | Timed attribute samples | 84.67→82.64→80.21 across intervals matching 100/600 per s exactly; also 100→93.2 in first ~40 s |
| Studio stamina mirror | Sprint hold, then rest | Server `Stamina` 100→68.9 while sprinting, regenerated to 100 at rest; HUD bar sources this attribute |
| Studio fall damage | Synthetic CFrame drops (~120 studs) + incidental landings | 100→51.3 on a drop, lethal on repeat (respawn at campsite); earlier incidental landing damage also observed (health 86.6). Exact per-drop accounting muddied by synthetic input persistence — formula itself headless-verified |
| Studio night look (after fog fix) | Scale 0.02, wait for Nighttime, sample + screenshot | FogColor sampled dark (0.06,0.08,0.13), FogEnd 320; screenshot shows daytime return leg with "sun is setting soon…" warning + hunger bar at ~74% matching attribute |
| Console | MCP | Only bootstrap + WorldGen lines; no errors from Time/Survival/TimeClient |
| Starvation to zero in-engine | — | **Not run** (600 s at scale 1); hunger floor + damage math headless-verified |

## Known issues

See KNOWN_ISSUES.md (KI-01 … KI-10). Headlines: plan terminology vs. source behaviour for "sprint-crouch"/"sprint-dash" (KI-01/KI-02); stamina and speeds are client-local only (KI-04); no first-person toggle code yet (KI-03); climb-tower prototype content needs a Phase 3 keep/remove decision (KI-07).

### Phase 5 results (2026-12-16) — incl. user-requested Phases 1–4 regression first

| Test | Result |
|---|---|
| Headless all suites (logic/phase1/worldgen/phase4/phase5) | **ALL CHECKS PASSED** ×5 |
| Phase 1 regression (Studio) | Bootstrap clean; invalid MovementState fires (`flying`/number/table/bool) dropped; server recorder: `idle->walk->idle` (crouch rate-limited) |
| Phase 2 regression (Studio) | Camera Classic→LockFirstPerson→Classic; crouch+shift = 8/1.168/`crouch`0.25; dash sampler max=44.0 JumpPower0 sawDash |
| Phase 3 regression (Studio) | `Ready=true seed=499226745 gen=1 valid=true pois=5`; Daytime reached |
| Phase 4 regression (Studio) | Clock 22.707→0.692 across midnight interval; hunger −2.989 over the interval = exact configured rate |
| Phase 5 far-spoof pickup | Fired PickupItem from ~280 studs away: rejected, snapshot empty, both berry pickups intact |
| Phase 5 near pickup | Fired at campsite berry: `berry:3` slot 1, world pickup destroyed (1 left) |
| Phase 5 eat | UseItem slot1: berry 3→2, hunger +25 net of drain (45.51→67.20 across samples) |
| Phase 5 drop | berry 2→1, `DroppedItems/Pickup_berry` count=1 spawned |
| Phase 5 invalids + select | Use(99)/Use("x")/Drop(999)/Pickup(12345)/Pickup(non-pickup)/Select(99) all rejected, snapshot unchanged; SelectSlot(3) → HotbarIndex=3, slot highlighted |
| Phase 5 HUD | Screenshot: hotbar slots + overlap bug found & fixed (raised above touch cluster, applied live in open Studio via MCP edit, no restart); re-screenshot clean |
| Console | Only bootstrap + WorldGen lines |

### Phase 6 results (2026-12-16)

| Test | Result |
|---|---|
| Headless (`phase6_test.lua` + all suites) | **ALL CHECKS PASSED** ×6 |
| Console / conversion | Bootstrap + WorldGen + `ResourceService ready trees=40 rocks=20 berryBushes=12` + `CampfireService ready (unlit, level 1, radius 30)`; no errors |
| Harvest (live, HarvestNode remote at a converted tree) | wood+2/stick+1 granted, tree `ResourceHealth` 3→2 |
| Automated gather loop | 17 harvest rounds → exactly wood=24, stick=12, stone=12 (trees+rocks) |
| Campfire upgrade (live) | Level 1→2, radius 30→45, costs deducted exactly (wood 24→4, stone 12→2, sticks untouched) |
| Campfire fuel/light | Stick-first consumption (12→10 over two adds), Lit=true, FuelSeconds ~21 after two sticks, FlameOuter transparency 0, PointLight enabled |
| Burn tick | Fuel 21→4 over the following interval while lit; LowFuel=true (<30 s) with client warning label Visible=true |
| HUD screenshot | Hotbar reads Wood x4 / Stick x10 / Stone x2 matching snapshot; campsite scene clean |
| Node respawn soak / valid upgrade_prompt path | **Not observed live** (120–180 s timers; prompt Triggered path exercised via identical remote handler) |

### Phase 7 results (2026-12-16)

| Test | Result |
|---|---|
| Headless (`phase7_test.lua` + all suites) | **ALL CHECKS PASSED** ×7 |
| Spawn/console | `AnimalService ready (15 animals)`; counts rabbit=8 deer=4 wolf=3; starter `club:1` in slot 1; console clean |
| Melee (live, club vs rabbit) | First hit 20→8 HP; point-blank retry killed (0 HP), `Pickup_raw_meat` loot spawned in DroppedItems; stamina cost sampled (100→94 after a swing+regen window) |
| Wolf hunt → downed (live) | Standing near wolf: bites wore health 100→3, lethal hit entered downed instead of death (Health pinned ~1–2, `Downed=true`, RevivePrompt on body, movement state `downed`) |
| Bleed-out (live) | After 30 s: `Downed=false`, character respawned at campsite platform |
| Revive by teammate | **Not run** — needs a second client (prompt + validation code-verified; KI-11) |
| Animal respawn (60 s) | Not observed live (session stopped earlier; code path shares the tested death handler) |

### Phase 8 results (2026-12-16) — headless + live retest

| Test | Result |
|---|---|
| Headless (`phase8_test.lua` + all 7 prior suites) | **ALL CHECKS PASSED** ×8 |
| Studio boot (Phase 8 build) | Bootstrap/WorldGen/Resource/Animal lines clean; Nighttime spawn verified multiple cycles (`The Hollow Stalker stirs...` / `...gone with the night.` in console) |
| Dawn despawn + proximity clear | Verified repeatedly: model removed at Dawn, `StalkerProximity` reset to 0, service `Dormant` |
| Proximity scoring (live) | Stationary player teleported to 15.7 studs: `StalkerProximity=0.695` matching formula (prox 0.826 × LOS × 0.85) |
| Attack damage | Player health worn 100→19 across stalker encounters this session (15-dmg bites); isolated bite sample missed due dawn timing — partial |
| Campfire repulsion / Encounter cues / vignette | **Not cleanly captured live** — fast-cycle nights (1.8–9 s at test scales) expired during tool latency between steps; logic headless-verified. Director cadence bug (timer reset per nightfall) found + fixed before retest |
| Bug found by retest | `Enum.KeyCode.MouseButton1 is not a valid member` errored on input events (Phase 7 attack binding). Fixed to `UserInputType.MouseButton1` in file + live Studio copy; click retest clean, no console error | |

### Phase 9 results (2026-12-16) — headless + applied, live pending next Play

| Test | Result |
|---|---|
| Headless (`phase9_test.lua` + all 8 prior suites) | **ALL CHECKS PASSED** ×9 (recipe/building references resolve, tiers ascending, station gate + affordability) |
| Build (disk place file) | All Phase 9 sources embedded verbatim; XML parses |
| Studio application | RunConfig/ItemDefinitions/Inventory/Survival/Bootstrap/InventoryClient/MovementClient edits + 6 new scripts created in open Edit DataModel via MCP; user's Play session verified still running afterwards (untouched, KI-12) |
| Live crafting/placing/prompts | **Pending next Play start** (current session intentionally not interrupted) |

## Next recommended task

**When Studio MCP is responsive again:** re-apply/verify Phases 10–17+20 Edit scripts in the already-open instance (check WorldGen partial pond edit first), then live-check on next Play: pond fishing, crafting tiers, placement/prompts, rescue escort, raid night, dungeon boss, weather, merchant trades, companion tame/follow, class select + passive spot-checks, campaign day advance at dawn (DevCycleScale fast cycles). Then **Phase 18/19/22 require explicit user authorization** (published two-place experience + DataStore production access + publishing) — do not start without it. Carry-overs: KI-11 two-client tests, KI-05 hardware, 100-seed sweep, mobile perf.

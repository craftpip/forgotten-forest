# IMPLEMENTATION_PLAN.md — The Forgotten Forest checklist

Derived from MASTER_PLAN.md (phases 0–22 + MVP §23). BALANCING.md is the source of truth for numbers; this file is the execution checklist. One phase at a time; run TEST_PLAN.md regression after each phase; update PROGRESS.md as you go.

## Phase 0 — Duplicate and inspect (DONE 2026-12-16)

- [x] Read destination specs completely (AGENTS.md, MASTER_PLAN.md, BALANCING.md)
- [x] Inspect original project read-only: structure, both Lua sources, build.py, headless test, git history, sandbox environment
- [x] Copy game files (src/, tests/) verbatim; build.py with isolation edits; source AGENTS.md → reference/; specs preserved byte-identical
- [x] Exclude: .git history/remote, lock files, caches, source skills/ library (not a dependency)
- [x] Isolation audit: no PlaceId/UniverseId/DataStore/remotes/asset IDs/absolute paths/symlinks; local-file place only
- [x] New local git repo + baseline commit (no remote)
- [x] Verify: headless suite ALL CHECKS PASSED; build succeeds (byte-identical place XML); Studio playtest walk/sprint/crouch/slide sequence OK, no console errors
- [x] Docs: PROGRESS / ARCHITECTURE / CHANGELOG / KNOWN_ISSUES / TEST_PLAN / this checklist

## Phase 1 — Technical architecture (DONE 2026-12-16, one item partial)

- [x] Extend build.py to embed new files; add `ReplicatedStorage/Shared/Config` (mirrors BALANCING.md: 180/15/90/15 cycle, campaign caps) + pure `Validate`/`RunStateMachine` utilities (Types placeholder deferred — no typed surface needed yet)
- [x] Server bootstrap + GameRunService with run state machine (Initializing → GeneratingWorld → WaitingForPlayers → Daytime → Sunset → Nighttime → Dawn → NextDay/Victory/Defeat…), double-transition guards, attributes published on `GameRun` folder
- [x] Remotes folder + first validated remote (`MovementState`: type/allowlist validation, per-player rate limit, server-derived noise) — proven by legitimate round-trip plus spoof/rate tests in Studio
- [x] Movement-state adapter: MovementClient publishes walk/sprint/crouch/slide/airborne/dead; server publishes state+noise attributes; behaviour unchanged, headless suite still green
- [x] MapSetup left untouched and working (Forest folder now doubles as the world-ready signal); ClimbTower isolation/removal stays a Phase 3 task (KI-07)
- [ ] Decision gate (user, carried into Phase 2): Input Action System vs UserInputService polling; Character Controller Library / Server Authority evaluation — do not migrate without approval
- [~] Acceptance (partial): single-client Studio playtest verifies authoritative server state + replication; true 2-client session still to run (KI-11, Phase 2)

## Phase 2 — Movement, camera, cross-platform input (DONE 2026-12-16, caveats noted)

- [x] Resolved with user: **dash only, slide removed** (KI-01); **no sprint while crouched** (KI-02); generic standard camera/input kept, Input Action System/CCL/Server Authority explained and deferred (ARCHITECTURE §5). Headless suite rewritten for dash first.
- [x] Camera: first/third-person toggle (`V` / D-pad Up / touch CAMERA) on the default camera, verified live. [ ] Custom sensitivity/FOV settings UI, reduced-shake/bob options → Phase 20 settings.
- [x] Input: touch buttons (DASH/CROUCH/SPRINT/CAMERA) + gamepad bindings (R1/B/L3/D-pad Up) in code; touch DASH verified by synthetic click. [ ] Real touch/gamepad hardware test (KI-05) — still pending.
- [~] Acceptance (partial): keyboard fully verified (headless + Studio); touch button verified synthetically; gamepad + real devices + 2-client session (KI-11) pending.

## Phase 3 — Procedural world generation (DONE 2026-12-16, perf/100-seed pending)

- [x] WorldGenerationService: server seed per run (random, or `DevSettings.WorldSeedOverride` in Edit), separate RNG streams via `WorldGen.chunkStreamSeed` (landmarks/vegetation/resources/loot/encounters/terrain), `GeneratorVersion` stored with the seed on `GeneratedWorld`
- [x] 1024×1024 prototype (STEP=8 terrain, 16,384 columns), 128-stud logical chunks (8×8), flat campsite reserve (radius 26, blend to 38), starter cabin + unlit fire pit + crates; POI templates: ruined cabin, abandoned camp, watchtower, supply cache (5 placed in the 110–420 ring). Zones 2–6 layout/content deferred to their phases (single-biome start, per plan)
- [x] Validation published as attributes: campsite flat, POIs ≥4, starter trees ≥20 within 170 studs; bounded placement retries (200/POI with slope+separation checks); chunked generation with yields (~ready <30 s in Studio)
- [x] ClimbTower + height scoreboard + old 340×340 world removed with MapSetup (KI-07 resolved, recoverable from git/original); `GameRunService` ready-signal moved to `GeneratedWorld.Ready`. Streaming configuration still default — tune with perf work (Phase 21)
- [~] Acceptance (partial): same-seed reproducibility verified in Studio (identical landmark positions + tree count across two runs); different seeds verified different; **100-seed automated harness not yet run** (Phase 22) and no mobile perf measurement yet

## Phase 4 — Day/night + survival stats (DONE 2026-12-16)

- [x] TimeService: 180/15/90/15 (BALANCING.md via RunConfig), server-published phase timing on the synchronized clock; TimeClient computes progress locally and drives ClockTime/lighting/atmosphere/fog per client; sunset + pre-sunset warnings; dev short cycles via `DevCycleScale` (live-rescaled phase ends). Environmental *audio* cues belong to Phase 20.
- [x] Server-authoritative hunger + stamina (+ exhaustion) in SurvivalService with Player attributes; starvation damage and fall damage (peak-speed sampling); HUD hunger bar + stamina bar read server attributes. Health itself remains the engine Humanoid (server-damaged). Caveat: sprint/dash gating still client-predicted at identical rates (server mirror is authoritative record; gating migration later — KI-04).

## Phase 5 — Interaction, items, inventory (DONE 2026-12-16)

- [x] InteractionService + ProximityPrompt validation server-side for **pickups** (distance/claim/capacity/alive/rate checks; atomic claim). Harvest/doors/containers/stations/NPC/rescue/revive plug into the same pattern in their phases
- [x] InventoryService: 5-slot hotbar + 8-slot backpack, stacking, drop/eat/select, data-driven ItemDefinitions with stable IDs, all-or-nothing grants (no duplication/overflow by construction + live far-spoof rejection). Backpack *upgrades*, swap-drag UI, shared storage, equipping tools: later phases (UI polish Phase 20)
- [~] Acceptance (partial): single-client live pickup/eat/drop verified; simultaneous two-player pickup race still to run (KI-11)

## Phase 6 — Resources + campfire (DONE 2026-12-16)

- [x] ResourceService: nodes with health/yields/visual depletion/respawn (tree/rock/berry); chop/mine/gather via validated prompt+remote. Hunting/tool requirements arrive with Phases 7/9 weapons
- [x] CampfireService: fuel/light/burn/extinguish-relight (stick-first, levels 1–6 radii 30→110, atomic upgrade costs, level persists unlit), flame/light/particles, low-fuel warning (client), `IsProtected` server query. Cooking (Phase 10) and weather fuel effects (Phase 14) plug into the same tick later

## Phase 7 — Wildlife + combat (DONE 2026-12-16, revive/multiplayer partial)

- [x] AnimalService/AI: rabbit/deer (wander/flee), wolf (investigate-at-range/chase/attack; retreat/flee when hurt), dead→loot+respawn; throttled PathfindingService repaths per animal coroutine
- [x] CombatService: **melee** server-validated (cooldown/stamina/selected weapon/range/cone/LOS), starter club + axe defined; ranged weapons, ammo, armor, traps/flashlight deferred to their crafting tiers/later phases
- [x] Death flow: downed + bleed-out + prompt revive (server-validated); solo bleed-out → respawn verified live. Spectator mode, drop/retain rules, team-wipe defeat, disconnect/reset exploit checks: later phases (lobby/session work Phase 18). Two-player revive live test pending (KI-11)

## Phase 8 — Horror + stealth (Hollow Stalker) (IMPLEMENTED + retested live 2026-12-16, partials noted)

- [x] Perception system (distance/LoS/movement noise 0.25/1/2/3 with hearing-gated noise events → last-known position), scored by headless-tested `PerceptionMath`
- [x] Stalker states Dormant/Roaming/Observing/Investigating/Stalking/Pursuing(+Attacking)/Searching/Repelled with campfire repulsion; `EncounterService` director pacing cues (text/vignette; audio Phase 20); later monsters deferred
- [~] Live Studio verification: spawn/despawn/proximity verified; attack damage observed across encounters; campfire-repel + encounter-cue captures partial (fast-cycle timing) — recheck opportunistically in later phases

## Phase 9 — Crafting + building (IMPLEMENTED 2026-12-16; live check next Play)

- [x] Data-driven recipes T1–T3 (T4/T5 content deferred), CraftingService validation (station tier/materials/capacity, atomic)
- [x] BuildingService: client ghost preview/rotate, server validation (distance/ground/overlap/campsite+pit protection/affordability), dismantle full refunds, functional bed/storage/farm/stations. Structure health/repair, grid snapping, and a numeric build limit arrive with later balance/performance passes

## Phase 10 — Food, cooking, farming, fishing (IMPLEMENTED on disk 2026-12-16; Studio apply/live pending)

- [x] Foods + hunger/heal values, campfire/station cooking recipes (cooked fish/meat T1, stew T3), farm plots with growth stages/watering/seed recovery, fishing pond + dock + rod + timed catches (raw/golden fish). Mushroom/vegetable food sources and hunger *buffs* beyond heal values arrive with biomes/content phases

## Phase 11 — Exploration and progression (IMPLEMENTED on disk 2026-12-16; Studio live pending)

- [x] Schematic world map (player/camp/discovered POI markers, fog by discovery radius) + compass; weighted loot tables with guaranteed drops per container type (dawn respawn); zone materials by distance (zones 1–6 boundaries in pure WorldGen). Biome *content* (distinct assets/hazards per zone beyond materials) remains incremental with later content phases

## Phase 12 — Rescues + story (IMPLEMENTED on disk; live pending)

- [x] Four rescues (guarded survivors at landmarks): clue/objective flow, guard wolves, bandage stabilization, pathfinding escort with stuck-safe repathing, campfire delivery + campaign credit. Survivor camp contributions/XP-season rewards beyond campaign credit deferred

## Phase 13 — Raids, dungeons and bosses (IMPLEMENTED on disk; live pending)

- [x] Sunset-warned night raids (bandits vs players/structures with structure health); one bunker dungeon (hatch teleport in/out, pillars, guaranteed loot); Corrupted Alpha boss with telegraphed slam + dawn reset. More dungeon templates/boss phases deferred

## Phase 14 — Weather + world events (IMPLEMENTED on disk; live pending)

- [x] Daily weighted weather (clear/rain/fog/wind/storm) with client rain/fog effects and campfire burn multipliers; supply-drop events landing as loot containers. Merchant arrivals are the Phase 15 wanderer (permanent); meteor/raid-event mutual exclusion is implicit via the director cadence

## Phase 15 — Trading + companions (IMPLEMENTED on disk; live pending)

- [x] Wanderer merchant with daily-reset validated trades (menu client); rabbit taming with berry cost, Follow/Stay toggle, catch-up teleport, companion limits (Beastmaster 2). Companion healing/recovery beyond following deferred

## Phase 16 — Complete 99-night campaign (IMPLEMENTED on disk; live pending)

- [x] Separate counters (physical nights, campaign day, rescues, bed tiers, endless nights); advance = 1 + rescues + bed tiers (cap 9) once per completed night; difficulty bands; Victory at ≥99 with Basic/CompleteRescue endings → Endless Mode; optional HardcoreEnabled duration modifiers (enemy/resource modifiers deferred)

## Phase 17 — Classes + permanent progression (IMPLEMENTED on disk; persistence pending Phase 19)

- [x] Nine classes with starting kits, one-time selection, session XP/levels, passive hooks in owning services. Permanent (cross-session) class/XP persistence arrives with Phase 19 DataStores

## Phase 18 — Lobby + multiplayer sessions **[BLOCKED — needs user authorization + published two-place experience]**

- [ ] Lobby place, party flow, TeleportService reserved servers (same run identity), scaling/failure handling. Architecture already supports shared authoritative state; live teleport cannot be tested in Studio playtests

## Phase 19 — Saving and persistence **[BLOCKED — needs user authorization for DataStore/production access]**

- [ ] Profile + run DataStores (seed-reconstruction, UpdateAsync, session locking, dev/prod split). Do not enable Studio production-data access without approval; in-memory session state only until then

## Phase 20 — UI, sound and visual identity (LITE done; full pass pending)

- [x] Settings client (mouse sensitivity, reduced-effects honored by HorrorClient); gameplay HUDs exist per system (health via engine + hunger/stamina bars, hotbar, build/craft/map/class/merchant panels)
- [ ] Full audio pass (spatial populating, campfire/wind/thunder/monster mixes), art-direction polish (spawn platform patchiness, uniform trees), accessibility beyond reduced vignette, content-maturity questionnaire before release

## Phase 21 — Security and performance (budgets set; device work pending)

- [x] Server validation patterns already enforced per-system since Phase 1 (types/ranges/distance/cooldowns/rate limits/ownership); `RunConfig.Performance` budgets recorded
- [ ] Device profiling (mobile FPS/memory), replication/RemoteEvent volume review, movement cross-checks (server speed/state validation) — needs hardware + profiling sessions

## Phase 22 — Testing and release **[BLOCKED at publish step — needs user authorization]**

- [x] Per-phase headless + Studio regression habit established (TEST_PLAN.md)
- [ ] 100-seed generation sweep, 1/2/5-player runs, platform matrix, persistence suite, dev-tools pass (seed/time/resource/debug commands), private test publish — pending Phases 18/19 + authorization

## MVP vertical slice (plan §23) status

Independent copy ✓ · movement ✓ · switchable camera ✓ · keyboard/touch/gamepad bindings (hardware untested) · one biome ✓ (zones tinted) · campsite ✓ · day/night ✓ · health/hunger/stamina ✓ · inventory/hotbar ✓ · tree chopping ✓ · wood gathering ✓ · basic food ✓ · campfire lighting/fuel ✓ · crafting stations ✓ · melee weapons ✓ · hostile animals ✓ · supernatural night creature ✓ · basic stealth ✓ (noise vs stalker) · death/restart ✓ (downed/bleed-out) · shared state for multiple test clients (single-client verified; 2-client pending KI-11) · 5-night prototype campaign (campaign logic ✓, needs a live 5-night soak) — **MVP feature-complete on disk; live soak + 2-client + device tests remain.**

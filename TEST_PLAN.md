# TEST_PLAN.md — The Forgotten Forest

Rules: never mark a test passed without running it. Distinguish **headless** (lua5.4 + mocked Roblox API) from **Studio** (real engine via Vinegar Flatpak / MCP) from **device** (real touch/gamepad hardware or Studio device emulation). Re-run the full regression set after every phase.

## Standard pre-build checks (every change)

1. `lua5.4 tests/logic_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
2. `lua5.4 tests/phase1_test.lua` → must end with `ALL CHECKS PASSED`, exit 0 (add one suite per phase for new pure modules).
3. `lua5.4 tests/worldgen_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
4. `lua5.4 tests/phase4_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
5. `lua5.4 tests/phase5_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
6. `lua5.4 tests/phase6_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
7. `lua5.4 tests/phase7_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
8. `lua5.4 tests/phase8_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
9. `lua5.4 tests/phase9_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
10. `lua5.4 tests/phase10_test.lua` → must end with `ALL CHECKS PASSED`, exit 0.
11. `lua5.4 tests/phase11_test.lua` → `ALL CHECKS PASSED`
12. `lua5.4 tests/phase12_test.lua` → `ALL CHECKS PASSED`
13. `lua5.4 tests/phase13_test.lua` → `ALL CHECKS PASSED`
14. `lua5.4 tests/phase14_test.lua` → `ALL CHECKS PASSED`
15. `lua5.4 tests/phase15_test.lua` → `ALL CHECKS PASSED`
16. `lua5.4 tests/phase16_test.lua` → `ALL CHECKS PASSED`
17. `lua5.4 tests/phase17_test.lua` → `ALL CHECKS PASSED`
18. `lua5.4 tests/phase20_test.lua` → `ALL CHECKS PASSED`
19. `python3 build.py` → writes `ForgottenForest.rbxlx`, XML must parse (build fails otherwise).
20. Studio Play (F5 or MCP playtest): zero console errors/warnings from game scripts; screenshot shows world + HUD; stop play and confirm Edit opens cleanly.

## Regression — inherited movement (must pass after every phase)

Headless suite (`tests/logic_test.lua`, 8 scenarios) covers, in this copy (Phase 0 run: all passed):

1. Spawn defaults: WalkSpeed 16, JumpPower 58, HUD + step sound created.
2. Idle: stamina stays 100.
3. Sprint: WalkSpeed 34, stamina drains (24/s), FOV widens, gait speed 1.6×.
4. Dash (Phase 2 replaced slide): burst to 45, decays, jump disabled mid-burst, upright (no hip drop/pose/dust), gait 1.9×.
5. Slide ends: jump/hip/pose/dust restored, sprint resumes if Shift held.
6. Slide gating: `C` does nothing when not sprinting (and, per scenario 7, while crouched).
7. Crouch: speed 8, HipHeight −0.83 (feet stay grounded), camera −0.6, pose applied, jump retained, sprint/slide blocked while crouched, gait blend 0.55 at 0.5× speed, stop-fade to 0.001, clean restore on release; `X` works as Studio-safe crouch key.
8. Exhaustion: at ≤0.001 stamina sprint cuts out; blocked until regen to 40; then sprint allowed again.

Studio spot-checks (persistent states, sampled live): walk displacement, sprint-held WalkSpeed/FOV, crouch-held WalkSpeed/HipHeight/CameraOffset. Transient states (mid-slide, jump apex) need video capture or human play — see KI-06.

## Functional tests by phase (pending — add results as phases land)

- **Phase 1 (architecture):** multi-client Studio server (1 client + test clients) sees identical authoritative run state; movement adapter reports correct states (idle/walk/sprint/crouch/slide/airborne) server-side; remotes reject malformed args (wrong types, NaN, oversized numbers, spoofed instances) without errors or state change; rate limiting trips on spam.
- **Phase 2 (camera/input):** first↔third-person toggle (mouse, touch button, gamepad D-pad), sensitivity/FOV settings persist per session, no avatar clipping blocking vision in first person; sprint/crouch/dash reachable on touch (buttons) and gamepad (stick-press/B/shoulder per final bindings); hold-vs-toggle options work; PreferredInput switches prompt glyphs when device changes.
- **Phase 3 (procedural world):** ≥100 seeds generated in Studio/headless harness: different seeds differ, same seed+generator version reproduces layout/resources; campsite flattened and safe, no enemy spawns in starter protection, mandatory objectives reachable, no overlapping major structures; generation yields (no server freeze) and completes before players spawn; 1–5 clients see the same world.
- **Phase 4 (time/survival):** full 300 s cycle (or dev-shortened cycle) syncs `ClockTime`/lighting across clients; sunset warning fires; health/hunger/stamina change server-side only; starvation damage, fall damage rules, exhaustion behaviour verified.
- **Phase 5 (interaction/inventory):** two players interact with the same pickup simultaneously — exactly one obtains it, no duplication, no overflow loss; swap/drop/equip atomic; quest items flagged; ProximityPrompt distance validated server-side (teleporting client attempts rejected).
- **Phase 6 (gathering/campfire):** chop/mine/harvest yields correct items once per node state; campfire light/fuel/upgrade/relight/protection radius server-checked; fire-out removes protection but keeps upgrades.
- **Phase 7 (wildlife/combat):** server-validated hits only (out-of-range/cooldown-failed swings deal 0), projectile/ammo accounting, dash evasion without i-frame exploits; downed → revive/bleed-out, disconnect/reset exploits tested.
- **Phase 8 (horror/stealth):** crouch-quiet approach vs. sprint approach changes stalker's investigation target; last-known-position searching (no omniscience); flashlight/light repulsion; encounters paced by director (no overlapping major attacks); accessibility toggles (shake/flashing) honoured.
- **Phase 9 (crafting/building):** craft without materials/station rejected; placement preview ≠ final (server collision/distance/material checks); overlap, blocking campsite services/paths/rescues rejected; dismantle refund exact; build limit enforced.
- **Phase 10 (food/farming/fishing):** hunger values, cooking timers, growth stages, fishing zones; no progression without the required station/tool.
- **Phase 11 (map/loot/biomes):** fog-of-war, markers, compass; loot tables weighted + mandatory items guaranteed reachable; biome content gates by campfire level where designed.
- **Phase 12 (rescues/story):** all 4 rescues completable in generated worlds; escort NPC recovers from stuck states; rescue grants exactly one campaign bonus (unique count).
- **Phase 13 (raids/dungeons/bosses):** warning → budget-limited raid → completion rewards once; phases telegraphed; multiplayer scaling by budget, not raw HP multiplication.
- **Phase 14 (weather/events):** scheduler prevents simultaneous incompatible majors; weather effects on fire/fuel/visibility match config.
- **Phase 15 (merchants/companions):** transactions server-validated (no negative/duplicate trades); companion caps and stuck recovery.
- **Phase 16 (99-night campaign):** physical nights vs. campaign days tracked separately; advance = 1 + rescues + unique bed tiers (max 9) applied once per completed night; skipped numbers never skip story/difficulty triggers; day 99 victory incl. endings; endless mode continues scaling.
- **Phase 17 (classes/progression):** each class completable without purchases; permanent unlocks/XP survive run resets; run inventory does not leak into profile data.
- **Phase 18 (lobby/teleport):** solo + party reserved-server flows, partial-teleport failure handling, same run identity for party, rejoin policy — requires an authorized published experience (Studio playtest cannot validate live teleports).
- **Phase 19 (persistence):** save/resume at dawn/objectives/periodic/exit/shutdown; failed and duplicate saves are safe (UpdateAsync + session locking); corrupted/missing fields fall back without data wipe; generator-version migration; dev vs. production stores separated. **Do not enable Studio access to production data without authorization.**
- **Phase 20 (UI/audio/accessibility):** HUD legible and non-blocking at phone/tablet/console resolutions (device simulator + hardware where possible); gamepad navigation through every menu; reduced shake/flashing/bob, volume, UI scale settings work; important cues never audio-only.
- **Phase 21 (security/performance):** exploit battery from plan §21 (invalid/spammed remotes, duplication, impossible-distance harvesting, unauthorized damage/placement/rewards, movement exploits beyond sprint-34/slide tolerance, reconnect/session exploits); measure FPS/memory/server CPU on target-class devices (targets: ≥30 FPS low-end mobile, ≈60 PC), generation time, replication volume; profile with MicroProfiler/Scene Analysis before optimizing.

## Multiplayer tests

1-player, 2-player and 5-player Studio sessions (Test tab / multi-client): shared world/fire/campaign, individual inventories, simultaneous gathering and combat, revive, disconnect/reconnect, team defeat. Record player count and any desync per run.

## Procedural-generation tests

Seed harness (Phase 3): at least 100 seeds pre-release (plan §22); assert campsite, starter resources, rescue reachability, route navigability, determinism per generator version. Store failing seeds in KNOWN_ISSUES.md.

## Cross-platform tests

Keyboard/mouse, touchscreen (Studio device simulator + real phone where available), gamepad (emulator + real controller where available), small/large screens, first- and third-person. Linux note: Studio via Vinegar only; project must remain under `~/Documents` for Flatpak filesystem access.

## Phase 0 results (2026-12-16)

All Phase 0 checks in PROGRESS.md passed. Untested at Phase 0 (by design, not oversights): touch/gamepad controls, multiplayer beyond single-client Play (server script did generate the world alone), first-person mode (does not exist yet), persistence (does not exist yet), performance on mobile hardware.

## Phase 1 results (2026-12-16)

See the Phase 1 table in PROGRESS.md. Summary: `phase1_test.lua` 43/43 headless checks pass; movement regression suite unchanged and green; Studio verified bootstrap, run-state progression to Daytime, movement-attribute replication (idle/walk/airborne/crouch with server-derived noise), rejection of invalid remote args (`"flying"`, number, table, boolean), rate-limiting of back-to-back reports, and fast dev cycles via `DevCycleScale=0.01` (multiple physical nights, no illegal-transition warnings). **Not yet verified:** simultaneous 2-client session (KI-11) — still open after Phase 2.

## Phase 2 results (2026-12-16)

See the Phase 2 table in PROGRESS.md. Summary: dash-only design (slide removed) verified headless (burst/decay/gating/camera/touch-button creation) and in Studio via a client sampler thread — `Q` dash and touch-button dash both sampled at 43.9 max speed with JumpPower 0 mid-burst and server attribute `dash`; camera toggle Classic↔LockFirstPerson sampled live; crouch+shift stays at speed 8; airborne dash refused; console clean. **Not verified:** real touchscreen/gamepad hardware (bindings exist; only synthetic keyboard/mouse used), simultaneous 2-client session (KI-11), custom sensitivity/FOV settings (engine defaults in use).

## Phase 3 results (2026-12-16)

See the Phase 3 table in PROGRESS.md. Summary: `worldgen_test.lua` passes headless (chunk-stream determinism/separation, campsite blend, spacing, config); Studio verified two runs with `WorldSeedOverride=424242` produce **identical** landmark positions and tree counts, random-seed runs produce different layouts, `ValidationPassed=true` (5 POIs, flat campsite, ≥20 starter trees) across seeds, `GameRunService` reaches Daytime via the new `Ready` signal, console clean. **Not yet verified:** automated 100-seed sweep (Phase 22), mobile/desktop perf of the 1024 world + ~1,100 vegetation instances (Phase 21), multi-client same-world visibility (KI-11).

## Phase 4 results (2026-12-16)

See the Phase 4 table in PROGRESS.md. Summary: `phase4_test.lua` passes headless (DayCycle mapping/factors, hunger/stamina/fall math). Studio verified at DevCycleScale 0.02: all four phases cycled on the client (ClockTime swept 0.01→23.65, brightness floor 0.55 at night, sunset warning became visible); hunger drained at exactly the configured rate across multiple timed samples; server stamina drained while sprinting (100→68.9 sampled) and regenerated to 100 at rest; fall damage from repeated ~120-stud drops (100→51.3, then lethal → respawn); night fog colour sampled dark after the fog fix; HUD screenshot shows hunger bar matching the attribute. **Not verified:** starvation-to-zero in-engine (600 s drain; logic covered headless), exact damage-per-drop accounting (synthetic teleports + residual virtual-key movement muddied samples), stamina gating authority (client still predicts sprint gating — see KI-04).

## Phase 5 results (2026-12-16) — incl. requested Phases 1–4 regression

Per user request, Phases 1–4 were re-tested live before Phase 5 verification (details in PROGRESS.md Phase 5 table): Phase 1 spoof/rate-limit sequence via server-side recorder (`idle->walk->idle`); Phase 2 camera toggle both ways, crouch-suppresses-sprint, dash burst (44.0/JumpPower 0); Phase 3 ready/validation/Daytime; Phase 4 midnight clock wrap + exact hunger rate. All passed. Phase 5 live: far-spoof pickup rejected (snapshot empty, pickups intact), near pickup granted (`berry:3`), eat restored +25 hunger, drop spawned world pickup, invalid remotes rejected with snapshot unchanged, selection highlight works. **Not verified:** simultaneous two-client pickup race (KI-11).

## Phase 6 results (2026-12-16)

Headless `phase6_test.lua` passes (campfire radii/costs, fuel clamp/burn, atomic upgrade payment). Studio (applied via MCP into the open instance, no restart): ResourceService converted 40 trees/20 rocks/12 berry bushes; single harvest granted wood+2/stick+1 with node health 3→2; automated loop gathered exactly 24 wood/12 stick/12 stone; campfire upgrade 1→2 deducted exact costs (radius 45); stick-first fueling lit the fire (flame visible, light on), burn tick decreased fuel, LowFuel warning visible at <30 s. **Not verified live:** node respawn after 120–180 s timers, prompt-hold path distinct from the identical remote handler, cooking/weather hooks (later phases).

## Phase 7 results (2026-12-16)

Headless `phase7_test.lua` passes (weapon defs/config, cone/target selection incl. blocked/out-of-range/perpendicular cases). Studio (open instance, no restart): 15 animals (8 rabbit/4 deer/3 wolf) spawned clean; starter club in slot 1; club melee killed a rabbit (20→8→0 across repositioned swings, `Pickup_raw_meat` loot spawned, stamina charged per swing); wolf bites wore the player 100→3 standing, next lethal hit entered **downed** (Health pinned, RevivePrompt present, movement state `downed`), and after the 30 s bleed-out the player respawned at camp. **Not verified:** teammate revive (needs second client, KI-11), animal 60 s respawn observation, LOS-blocked swing live case (logic headless-covered), ranged weapons (deferred).

## Phase 8 results (2026-12-16) — headless + live retest (partial)

`phase8_test.lua` passes headless. Live retest (user reopened Studio): nightfall spawn + dawn despawn verified across repeated fast cycles (console lines + model presence + proximity cleared to 0 at dawn); proximity at 15.7 studs measured 0.695 matching the formula. Attack damage observed across encounters (health 100→19 while funnelled near the stalker) but not isolated to a single bite sample; campfire-repulsion and encounter-cue captures remained partial (test-scale nights expired during tool latency). Retest also caught and fixed a Phase 7 bug: invalid `Enum.KeyCode.MouseButton1` (now `UserInputType.MouseButton1`), verified clean on click after the fix.

## Phase 9 results (2026-12-16) — headless + applied, live pending

`phase9_test.lua` passes headless (all recipe/building references resolve to real items, tier ordering, station/material gates). Phase 9 scripts were applied to the already-open Studio's Edit DataModel via MCP while a Play session ran untouched (verified still in Play afterwards; KI-12). **Live craft/place/prompt checks pending the next Play start**: craft axe at lit campfire, deny spear at tier 1 (no bench), place bench + wall (overlap/core rejections), storage deposit/withdraw round-trip, farm plant→60 s→harvest, dismantle refund, torch light on select, bandage heal.

## Phase 10 results (2026-12-16) — headless only so far

`phase10_test.lua` passes headless (food chain values/tiers, growth stages, watering halving, fishing config). **Studio application/live checks pending**: the open instance became MCP-unresponsive during the WorldGen pond edit (user Play session left untouched; no restart per KI-12). When responsive: verify/re-apply Phase 10 Edit scripts (check for partial WorldGen edit), then on next Play: fish a catch at the pond, cook fish/meat at campfire, stew at station, farm plant→water→harvest with seed return.

## Phases 11–17 + 20/21 results (2026-12-16) — headless only

Per-phase headless suites pass (`phase11` zones/loot refs, `phase12` rescue config, `phase13` raid/dungeon/structure-health config, `phase14` weather pick/multipliers, `phase15` trade refs, `phase16` campaign formula/bands, `phase17` classes/kits/XP/discount, `phase20` budgets) alongside all prior suites (18 total). **No live Studio verification yet for any of these phases** (instance MCP-unresponsive since Phase 10 application; KI-12 forbids agent restart). Live checklist on next responsive session + Play: loot a POI crate, discover POI on map, rescue escort, survive a raid night, enter bunker + boss slam dodge, weather change + supply drop landing, trade with wanderer, tame/follow rabbit, campaign day advance at dawn (fast cycle), class select + one passive spot-check (lumberjack wood bonus).

# PROGRESS.md — The Forgotten Forest

Last updated: 2026-12-16 (Phase 2 complete)

Status legend: `[ ]` Not started · `[~]` In progress · `[x]` Implemented and verified · `[!]` Blocked

## Current phase

**Phase 2 — Movement, camera and cross-platform controls: COMPLETE (with hardware caveats).**
User decisions applied: dash-only (slide removed), no sprint while crouched, generic standard camera/input for now (Input Action System / Character Controller Library / Server Authority explained and deferred — see ARCHITECTURE §5). Next: Phase 3 (procedural world). No survival gameplay implemented yet, by design.

## Completed phases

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

- None. Phase 2 complete; Phase 3 not started.

## Pending features

All of Phases 1–22 in MASTER_PLAN.md. See IMPLEMENTATION_PLAN.md for the full checklist with dependencies. Next: Phase 1.

## Blocked features

- None. Phase 2 decisions were made by the user (dash-only; no sprint-crouch; generic standard camera/input, deeper migrations deferred). Phase 3's tower-removal question (KI-07) should be surfaced before deleting prototype content.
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

## Known issues

See KNOWN_ISSUES.md (KI-01 … KI-10). Headlines: plan terminology vs. source behaviour for "sprint-crouch"/"sprint-dash" (KI-01/KI-02); stamina and speeds are client-local only (KI-04); no first-person toggle code yet (KI-03); climb-tower prototype content needs a Phase 3 keep/remove decision (KI-07).

## Next recommended task

**Phase 3 — Procedural world generation** (awaiting go-ahead):
1. WorldGenerationService: per-run server seed, separate RNG streams (terrain/biomes/landmarks/vegetation/resources/loot/encounters), generator version with the seed (plan §3.3).
2. 1024×1024 prototype (expand only after perf tests), 128-stud logical chunks, central campsite reserve, POI templates, zone 1 first.
3. Surface the KI-07 decision: remove/replace the climb tower + height scoreboard prototype content as the campsite/generator lands (don't silently delete a whole visible feature without noting it).
4. Validation harness: seed determinism + campsite/resource/objective reachability checks; chunked generation with yields; keep `GameRunService` world-ready signal working (Forest folder contract or replace it deliberately).
5. Carry-overs whenever convenient: true 2-client Studio session (KI-11), real touch/gamepad test (KI-05).

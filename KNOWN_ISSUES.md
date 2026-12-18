# KNOWN_ISSUES.md — The Forgotten Forest

Severity: Critical (blocks play/progress) · Major (feature wrong/missing vs. plan) · Minor (confusing/limited, workaround exists) · Info.

## KI-01 — RESOLVED (Phase 2): dash only, slide removed

- **Severity:** Major (design definition) — **resolved 2026-12-16 by user decision**
- **Resolution:** User chose "keep only dash, remove the slide". The sprint-slide (`C` key, hip drop, pose, dust, gait fade) was removed entirely and replaced with an upright dash: `Q` / gamepad R1 / touch DASH while moving (walk or sprint), grounded, not crouched, stamina ≥ 25; WalkSpeed 45 → 16 over 0.45 s, then 0.6 s cooldown; jump disabled during the burst. Verified headless + in Studio (Q key and touch-button click; server attribute `dash`, noise 3). The `C` key and `slide` state no longer exist (server rejects `slide` reports — allowlist derives from the noise table).

## KI-02 — RESOLVED (Phase 2): sprinting while crouched is not allowed

- **Severity:** Major (design definition) — **resolved 2026-12-16 by user decision** ("no, cannot sprint when crouch")
- **Resolution:** Source behaviour confirmed as the design: crouch wins — Shift/L3/touch-sprint while crouched does nothing (WalkSpeed stays 8), and dashing while crouched is also refused. Headless scenario 7 + Studio live sample (crouch+shift+W → `crouch`/0.25, WalkSpeed 8, HipHeight 1.168). Master-plan "sprint-crouching" language should be read as these transitions, not a combined speed.

## KI-03 — Camera toggle implemented (Phase 2); settings/clipping refinement remains

- **Severity:** Minor (was Major feature gap)
- **Detail:** `V` / gamepad D-pad Up / touch CAMERA button now toggles `Player.CameraMode` Classic ↔ LockFirstPerson on the generic default camera (user-approved approach). Verified in Studio (Classic → LockFirstPerson sampled live).
- **Remaining:** no custom sensitivity/FOV settings UI (engine defaults), first-person avatar-clipping behaviour is engine-default, gamepad D-pad binding untested on hardware. Revisit with Phase 20 settings/accessibility.

## KI-04 — Movement state is now server-visible; stamina/speeds still client-local

- **Severity:** Major (architecture, Phase 4)
- **Detail:** Phase 1 added the adapter: `MovementClient` reports state strings; `MovementStateService` validates, derives noise server-side, and publishes `MovementState`/`MovementNoise` attributes. But stamina still lives client-side and `WalkSpeed`/`JumpPower` are set by the client on its own Humanoid, and reported states are client-asserted (validated for shape/rate, not yet cross-checked against server-simulated movement).
- **Impact:** Survival stats (plan Phase 4 requires server-authoritative health/hunger/stamina) still need server budgets; enemy perception must tolerate asserted states until Server Authority or server movement checks exist; anti-cheat must tolerate legitimate sprint 34 / slide speeds.
- **Status:** Adapter done (Phase 1). Phase 4: server owns hunger (authoritative, drives starvation) and tracks stamina authoritatively from movement states, publishing attributes the HUD reads. Still open: sprint/dash *gating* uses client-predicted stamina (identical rates, so values track closely, but an exploiter's client could ignore its local gate — the server mirror would show sprinting at 0 stamina rather than preventing it). Movement cross-checks (server speed/state validation) belong to Phase 21 or a Server Authority decision.

## KI-05 — Touch/gamepad bindings added (Phase 2) but untested on real hardware

- **Severity:** Major (Phase 2 acceptance, partially met)
- **Detail:** Bindings now exist: touch buttons (DASH/CROUCH/SPRINT/CAMERA, toggles for crouch/sprint) and gamepad polling (R1 dash, B crouch, L3 sprint, D-pad Up camera) alongside keyboard. Touch DASH button verified in Studio via synthetic mouse click (dash burst sampled). **No real touchscreen or gamepad hardware test has been run** — gamepad code paths and touch UX (sizes, thumbstick conflicts) remain unverified.
- **Status:** Input-direction decision recorded (keep polling/generic standard for now; Input Action System deferred — see ARCHITECTURE §5). Do not claim cross-platform movement "works" until device/emulator tests pass (see TEST_PLAN.md).

## KI-06 — Studio automated playtest cannot capture transient states (jump/slide)

- **Severity:** Minor (test-method limitation)
- **Detail:** During Phase 0 MCP playtesting, synthetic keyboard holds have >1 s tool latency. The 0.8 s slide window and jump airtime ended before state could be sampled (slide recovery and JumpPower verified instead). Persistent states (sprint held, crouch held) sampled correctly.
- **Workaround:** Headless suite covers mid-slide/jump-power states deterministically; in Studio, verify transients via video capture or human play. Never report a transient as "verified in Studio" from a late sample.

## KI-07 — RESOLVED (Phase 3): climb tower + scoreboard removed with MapSetup

- **Severity:** was Minor→Major by Phase 3 — **resolved 2026-12-16**
- **Resolution:** On the user's "continue" after Phase 2 (with this removal explicitly flagged in the Phase 2 report), Phase 3 retired `MapSetup.server.lua` entirely — climb tower, checkpoints, kill pads, height scoreboard and the old 340×340 fixed world are gone from the place. `WorldGenerationService` replaces it (seeded 1024×1024 world, campsite, landmarks, validation). The tower remains recoverable from this repo's git history (Phase 0 commit) and from the untouched original sprint-slide project if ever wanted back.

## KI-08 — RESOLVED (Phase 4): synced day/night lighting; world still runtime-only

- **Severity:** Info — **resolved 2026-12-16**
- **Resolution:** `TimeService` publishes phase timing; each client's `TimeClient` renders ClockTime/lighting/atmosphere/fog from the synchronized clock (verified full-cycle sweep in Studio). Fixed 13.5 lighting removed from WorldGenerationService. The generated world still only exists during Play (by design) — press Play; use `DevSettings.WorldSeedOverride` for a deterministic test world.

## KI-09 — `build.py` in the source did not actually assert XML validity

- **Severity:** Minor (fixed in this copy)
- **Detail:** Source `AGENTS.md` claimed the build "asserts the output parses as XML"; the code only checked for CDATA terminators. This copy adds an `ElementTree.fromstring` check before writing (output byte-identical, verified).

## KI-12 — USER CONSTRAINT: never restart/kill the Roblox Studio app

- **Severity:** Info (standing instruction, 2026-12-16, repeated twice)
- **Detail:** The user does not want Studio restarted again and again: "I don't want you to restart the app again and again. Use the app what is already open… I have already given you the MCP" / "I don't want you to again restart it again, ever."
- **Rule for all future sessions:** Do NOT kill/relaunch the Studio process (no `pkill`, no `setsid flatpak run` relaunch). Work through the already-open Studio instance via MCP (`list_roblox_studios` → drive that instance). When built files change, either (a) apply the same edit directly in the open Edit DataModel via MCP script tools and sync to `src/`, or (b) ask before reloading the place inside the app. The user has granted MCP access precisely for this.

## KI-11 — Phase 1 multi-client acceptance only partially verified

- **Severity:** Minor (test coverage; Phase 2 to close)
- **Detail:** MASTER_PLAN Phase 1 acceptance asks for a local Studio server with multiple test clients sharing consistent authoritative state. Phase 1 verification used the MCP single-client playtest: server-side attributes were read on the Server datamodel and replication confirmed on the Client datamodel, and spoof/rate-limit cases were exercised — but two simultaneous clients were never in one session.
- **Workaround/status:** Phase 5's simultaneous-pickup test and Phase 7's teammate revive both need this session — neither ran yet (single-client MCP playtests only, so far). Downed→bleed-out→respawn verified solo in Phase 7; revive prompt + validation code-verified. Do not claim multiplayer acceptance until a true 2-client session runs.

## KI-10 — `ForgottenForest.rbxlx.lock` appears while Studio has the place open

- **Severity:** Info
- **Detail:** Normal Studio behaviour (also present in the source project). It is gitignored (`*.rbxlx.lock`) and must not be committed. Studio was left open in Edit mode after Phase 0 verification; close it without saving changes to the .rbxlx if a pristine tree is required (the file on disk was verified byte-identical to the freshly built artifact).

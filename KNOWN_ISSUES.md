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
- **Status:** Adapter done (Phase 1, verified). Server-authoritative stamina/survival budgets: Phase 4. Movement cross-checks: Phase 21 (or earlier if Server Authority is approved).

## KI-05 — Touch/gamepad bindings added (Phase 2) but untested on real hardware

- **Severity:** Major (Phase 2 acceptance, partially met)
- **Detail:** Bindings now exist: touch buttons (DASH/CROUCH/SPRINT/CAMERA, toggles for crouch/sprint) and gamepad polling (R1 dash, B crouch, L3 sprint, D-pad Up camera) alongside keyboard. Touch DASH button verified in Studio via synthetic mouse click (dash burst sampled). **No real touchscreen or gamepad hardware test has been run** — gamepad code paths and touch UX (sizes, thumbstick conflicts) remain unverified.
- **Status:** Input-direction decision recorded (keep polling/generic standard for now; Input Action System deferred — see ARCHITECTURE §5). Do not claim cross-platform movement "works" until device/emulator tests pass (see TEST_PLAN.md).

## KI-06 — Studio automated playtest cannot capture transient states (jump/slide)

- **Severity:** Minor (test-method limitation)
- **Detail:** During Phase 0 MCP playtesting, synthetic keyboard holds have >1 s tool latency. The 0.8 s slide window and jump airtime ended before state could be sampled (slide recovery and JumpPower verified instead). Persistent states (sprint held, crouch held) sampled correctly.
- **Workaround:** Headless suite covers mid-slide/jump-power states deterministically; in Studio, verify transients via video capture or human play. Never report a transient as "verified in Studio" from a late sample.

## KI-07 — Prototype climb-tower + height scoreboard conflicts with the survival design

- **Severity:** Minor now, Major by Phase 3
- **Detail:** `MapSetup.server.lua` builds a 64-object climb tower with sequential checkpoints, kill pads, a finish pad, `leaderstats.Height`, and a physical leaderboard banner. None of this exists in the master plan's campsite/procedural-forest design.
- **Impact:** Phase 3 world generation must replace or remove it (terrain that Tower sits on is also only 340×340, with rim mountains that would block routes to outer zones).
- **Status:** Kept verbatim for Phase 0 fidelity. Removal/replacement is a Phase 3 decision to surface to the user, not a silent Phase 0 edit.

## KI-08 — Fixed daytime lighting and runtime-only world (inherited sandbox behaviour)

- **Severity:** Info (Phase 3/4 work)
- **Detail:** `Lighting.ClockTime` is pinned to 13.5 and terrain/forest only exist during Play, not in Edit. Both are correct for the source sandbox but must be replaced by the day/night TimeService (Phase 4) and the procedural generator (Phase 3). Edit-mode newcomers may think the place is "mostly empty" — it is not; press Play.

## KI-09 — `build.py` in the source did not actually assert XML validity

- **Severity:** Minor (fixed in this copy)
- **Detail:** Source `AGENTS.md` claimed the build "asserts the output parses as XML"; the code only checked for CDATA terminators. This copy adds an `ElementTree.fromstring` check before writing (output byte-identical, verified).

## KI-11 — Phase 1 multi-client acceptance only partially verified

- **Severity:** Minor (test coverage; Phase 2 to close)
- **Detail:** MASTER_PLAN Phase 1 acceptance asks for a local Studio server with multiple test clients sharing consistent authoritative state. Phase 1 verification used the MCP single-client playtest: server-side attributes were read on the Server datamodel and replication confirmed on the Client datamodel, and spoof/rate-limit cases were exercised — but two simultaneous clients were never in one session.
- **Workaround/status:** Run a 2-client Studio Test-tab session in Phase 2 (also re-verifies `GameRun` state visibility from a second client). Do not claim Phase 1 multiplayer acceptance as fully verified until then.

## KI-10 — `ForgottenForest.rbxlx.lock` appears while Studio has the place open

- **Severity:** Info
- **Detail:** Normal Studio behaviour (also present in the source project). It is gitignored (`*.rbxlx.lock`) and must not be committed. Studio was left open in Edit mode after Phase 0 verification; close it without saving changes to the .rbxlx if a pristine tree is required (the file on disk was verified byte-identical to the freshly built artifact).

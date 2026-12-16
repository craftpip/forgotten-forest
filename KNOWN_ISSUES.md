# KNOWN_ISSUES.md — The Forgotten Forest

Severity: Critical (blocks play/progress) · Major (feature wrong/missing vs. plan) · Minor (confusing/limited, workaround exists) · Info.

## KI-01 — "Sprint-dashing" in the plan is the sprint-slide; there is no separate dash ability

- **Severity:** Major (design definition, Phase 2)
- **Found:** Phase 0 inspection of `src/MovementClient.client.lua`.
- **Detail:** MASTER_PLAN Phase 2/7 refers to "sprint-dashing" and a dash for evasion (plan §2.4 proposes `Q` / right shoulder). The source implements exactly one burst move: pressing `C` while sprinting starts a **slide** — WalkSpeed 34 decaying to 14 over 0.8 s, **no speed boost**, jump disabled, 25 stamina, 0.6 s post-slide cooldown. There is no double-tap, dedicated dash key, i-frame, or directional dash.
- **Impact:** Phase 2 must decide: keep slide-only (preserve source behaviour) and map plan "dash" language onto it, or add a distinct dash. Do not assume they are the same thing in tests.
- **Workaround/status:** Documented here and in ARCHITECTURE.md. Open decision for Phase 2.

## KI-02 — Sprint and crouch do not combine: crouch suppresses sprint

- **Severity:** Major (design definition, Phase 2)
- **Found:** Phase 0 inspection + headless test scenario 7.
- **Detail:** MASTER_PLAN/AGENTS describe "combined sprinting and crouching" / "sprint-crouching" as an existing feature. In the source, holding crouch (Ctrl/`X`) while holding Shift results in crouch speed 8 — sprinting is explicitly disabled while crouched (so Shift cannot stand the player up into a straight-legged run), and sliding while crouched does nothing.
- **Impact:** Phase 2 acceptance ("sprint-crouching works") needs a precise definition: preserve source behaviour (crouch wins) or introduce a true sprint-crouch speed. Stealth noise model (plan §8.3: crouch 0.25 / walk 1.0 / sprint 2.0 / dash 3.0) depends on this.
- **Workaround/status:** Source behaviour preserved and verified. Open decision for Phase 2.

## KI-03 — No first-person/third-person camera toggle exists yet

- **Severity:** Major (missing feature, Phase 2 — not a defect in the inherited sandbox)
- **Detail:** The client only tweaks the default camera (`CameraOffset` drops, FOV 70/78/88). There is no camera-mode toggle key, sensitivity setting, or first-person clipping handling. Players can manually zoom with Roblox defaults, but the plan's switchable camera (§2.3, key `V` proposed) is unimplemented.
- **Status:** Phase 2 work. Touch/gamepad camera is engine-default only and untested on hardware.

## KI-04 — Movement state is now server-visible; stamina/speeds still client-local

- **Severity:** Major (architecture, Phase 4)
- **Detail:** Phase 1 added the adapter: `MovementClient` reports state strings; `MovementStateService` validates, derives noise server-side, and publishes `MovementState`/`MovementNoise` attributes. But stamina still lives client-side and `WalkSpeed`/`JumpPower` are set by the client on its own Humanoid, and reported states are client-asserted (validated for shape/rate, not yet cross-checked against server-simulated movement).
- **Impact:** Survival stats (plan Phase 4 requires server-authoritative health/hunger/stamina) still need server budgets; enemy perception must tolerate asserted states until Server Authority or server movement checks exist; anti-cheat must tolerate legitimate sprint 34 / slide speeds.
- **Status:** Adapter done (Phase 1, verified). Server-authoritative stamina/survival budgets: Phase 4. Movement cross-checks: Phase 21 (or earlier if Server Authority is approved).

## KI-05 — Custom input is keyboard-only; touch and gamepad movement untested

- **Severity:** Major (Phase 2 acceptance)
- **Detail:** Sprint/crouch/slide are polled from `UserInputService` keyboard state. Mobile buttons (sprint/crouch/dash/interact) and gamepad bindings from plan §2.4 do not exist; the character still moves via Roblox default touch/gamepad controls, but sprint/crouch/slide are unreachable on those devices today.
- **Status:** Phase 2 work. Also evaluate migrating to the Input Action System (current Roblox best practice; user must enable `Workspace.PlayerScriptsUseInputActionSystem`). Do not claim cross-platform movement works until device/emulator tests pass (see TEST_PLAN.md).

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

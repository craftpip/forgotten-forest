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

## KI-04 — Movement state and stamina are client-local and invisible to the server

- **Severity:** Major (architecture, Phase 1)
- **Detail:** `MovementClient` keeps stamina/sprint/slide/crouch in local variables and sets `WalkSpeed`/`JumpPower` on its own Humanoid. The server has no view of movement state, and survival stats (plan Phase 4 requires server-authoritative health/hunger/stamina) cannot be built on this as-is.
- **Impact:** Enemy perception/noise (plan §8.3), stamina budgets, and movement anti-cheat all need a Phase 1 adapter: expose movement state read-only (attributes) and move authoritative survival budgets server-side, tolerating legitimate sprint 34 / slide speeds.
- **Status:** Planned Phase 1 work; no code changed in Phase 0.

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

## KI-10 — `ForgottenForest.rbxlx.lock` appears while Studio has the place open

- **Severity:** Info
- **Detail:** Normal Studio behaviour (also present in the source project). It is gitignored (`*.rbxlx.lock`) and must not be committed. Studio was left open in Edit mode after Phase 0 verification; close it without saving changes to the .rbxlx if a pristine tree is required (the file on disk was verified byte-identical to the freshly built artifact).

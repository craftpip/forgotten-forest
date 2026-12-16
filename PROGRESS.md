# PROGRESS.md — The Forgotten Forest

Last updated: 2026-12-16 (Phase 0 complete)

Status legend: `[ ]` Not started · `[~]` In progress · `[x]` Implemented and verified · `[!]` Blocked

## Current phase

**Phase 0 — Project initialization and inspection: COMPLETE.**
Awaiting instruction to begin Phase 1 (Technical architecture). No survival gameplay implemented yet, by design.

## Completed phases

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

- None. Phase 0 stopped as instructed; Phase 1 not started.

## Pending features

All of Phases 1–22 in MASTER_PLAN.md. See IMPLEMENTATION_PLAN.md for the full checklist with dependencies. Next: Phase 1.

## Blocked features

- None for Phase 1 planning/work in this copy.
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

## Known issues

See KNOWN_ISSUES.md (KI-01 … KI-10). Headlines: plan terminology vs. source behaviour for "sprint-crouch"/"sprint-dash" (KI-01/KI-02); stamina and speeds are client-local only (KI-04); no first-person toggle code yet (KI-03); climb-tower prototype content needs a Phase 3 keep/remove decision (KI-07).

## Next recommended task

**Phase 1 — Technical architecture** (awaiting go-ahead):
1. Add the Phase 1 hierarchy around the untouched movement scripts (Shared/Config mirroring BALANCING.md, Remotes folder, ServerScriptService bootstrap/services skeleton, StarterPlayerScripts controllers) — exact file list in IMPLEMENTATION_PLAN.md.
2. Expose movement state (walk/sprint/crouch/slide/airborne + noise level) from `MovementClient` via attributes/adapter without changing its behaviour; keep the headless suite green.
3. Decide (with user) the input direction: keep `UserInputService` polling vs. migrate to the Input Action System (needs `Workspace.PlayerScriptsUseInputActionSystem = Enabled`, a user setting), and whether to evaluate Roblox's Character Controller Library / Server Authority — both replace parts of the inherited movement approach, so they are approval gates, not Phase 1 defaults.

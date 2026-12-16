# CHANGELOG.md — The Forgotten Forest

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

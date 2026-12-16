# Sprint & Slide — Roblox game

A movement sandbox: a square spawn box, then natural uneven forest terrain
beyond it, where the player can run, sprint, jump and slide. This is the
"our Roblox game" project folder.

## Player request (verbatim intent)

> "In Roblox in which I can run, sprint, jump and move around and also slide and
> on an empty platform."

So: movement only for now — no objectives/collectibles yet. The spawn is a
flat square box; everything beyond it is generated uneven terrain with forest.

## Controls

| Key            | Action                                   |
| -------------- | ---------------------------------------- |
| `W A S D`      | Move (WalkSpeed 16)                      |
| `Left Shift`   | Sprint (WalkSpeed 34, drains stamina)    |
| `Space`        | Jump (JumpPower 58)                      |
| `C`            | Slide — **only while sprinting**, does **not** boost speed (34 decaying to 14 over 0.8 s, 0.6 s cooldown, costs 25) |
| `Ctrl` / `X`   | Crouch (WalkSpeed 8, body sinks ~0.83 studs). In Studio use `X`: Ctrl+W/A/S/D are editor shortcuts (Close/Select All/Save/Duplicate), so Ctrl+WASD may not reach the game there; Ctrl works normally in the published game |

Animations: the built-in `RunAnim`/`WalkAnim` playback is sped up to 1.6x while
sprinting, and cut instantly to near-zero weight during a slide (`AdjustWeight(0.001, 0)`),
replaced by a procedural pose. Never Play/Stop the default Animate tracks from this
script — Animate owns their lifecycle (it destroys/reloads them on pose switches);
external Play() resurrects destroyed tracks as duplicates that keep looping after
input stops. While crouching and moving, both gait tracks stay listed at reduced
weight/speed under the squat pose so the legs step and sprint can restore their
weights afterwards; when crouch-walking stops, gait weight fades out over ~0.18 s
instead of snapping the legs to the static squat. Gait weights are never driven to
exactly 0 (slide/idle use `0.001`): zero-weight tracks drop out of
`GetPlayingAnimationTracks()` and cannot be restored if input flickers, leaving
the character moving with no gait. Sprinting is disabled while crouched, so Shift
while holding Ctrl cannot stand the character up into a straight-legged run. The
engine’s built-in looping `Running` footstep Sound is silenced; footsteps are
played from a custom `StepSound` triggered by actual foot-ground contact
(per-foot height vs raycast ground) so taps land with the feet. Pitch/volume
vary per mode (walk normal, sprint harder, crouch soft/slow, slide silent).
The pose system supports both R15 rigs: joints that
are `AnimationConstraint` are driven every `RunService.PreSimulation` by composing
a `Transform` on top of the Animator's evaluation (reset to identity when the pose
clears); legacy `Motor6D` joints are posed once via `C0` and restored on clear.
Slide pose throws the legs forward and leans the torso back; crouch pose is a deep
squat bent over forward at the waist (hips back, knees folded forward, ankles flat,
head centered over the feet) with `Humanoid.HipHeight` lowered so the feet stay on
the ground. A dust `ParticleEmitter`
(`rbxasset://textures/particles/smoke_main.dds`) is parented to the HumanoidRootPart
during the slide.

Do not download or copy animation assets from other people's games — those are
owned by their creators. Use Roblox's built-in animations and code-driven
poses, which is what this project does.

Stamina: 100 max, drains 24/s while sprinting, regenerates 20/s. Slides cost
25. When stamina drops to <= 0.001 the player is "exhausted" until it recovers
to 40, which prevents sprint stutter. (The epsilon matters: an exact `== 0`
test let float drift leave the bar stuck just above zero and sprint never
cut out.)

## Layout

```
sprint-slide/
  AGENTS.md                     this file
  src/MovementClient.client.lua  -> StarterPlayer.StarterPlayerScripts (LocalScript)
  src/MapSetup.server.lua        -> ServerScriptService (Script)
  build.py                       generates SprintSlide.rbxlx from src/
  SprintSlide.rbxlx              generated Roblox place file (do not hand-edit)
```

`src/` is the source of truth. The `.rbxlx` is a build artifact.

## Build

```
python3 build.py
```

`build.py` embeds the two Lua files into Roblox XML and asserts the output
parses as XML. No external tools, Rojo, or network access are required
(GitHub release downloads are blocked on this machine).

## Test

Headless logic tests (no Studio, no display; runs in a few seconds):

```
lua5.4 tests/logic_test.lua
```

`tests/logic_test.lua` mocks the Roblox API (Instance/signals/Vector3/CFrame/
Enum/UDim2/ParticleEmitter/AnimationTrack, `task.spawn`, `math.clamp`) and drives
`MovementClient.client.lua` frame by frame through all eight scenarios. It must
print `ALL CHECKS PASSED` before building. Then open the place in Studio:

```
flatpak run org.vinegarhq.Vinegar /home/boniface/Documents/roblox-games/sprint-slide/SprintSlide.rbxlx
```

Then press **F5** (Play) and check:

1. The `MOVEMENT` HUD panel appears top-left and the stamina bar bottom-centre.
2. `W` moves the character forward at normal speed.
3. Hold `Shift` + `W`: character speeds up, FOV widens slightly, stamina drains.
4. Release `Shift`: stamina regenerates.
5. Press `Space`: character jumps.
6. While sprinting, press `C`: camera drops, FOV punches out, the run animation
   fades, the character drops its hips into a feet-first slide pose with dust,
   moving at sprint speed 34 (no boost) and decaying to 14 over 0.8 s, then
   everything returns to normal. Pressing `C` while not sprinting does nothing.
7. Hold `Ctrl`: the character sinks into a deep squat (body drops ~0.83 studs,
   knees fold, feet stay on the floor), moves at 8, and the camera lowers.
   Releasing `Ctrl` restores standing. Cannot sprint or slide while crouching.
8. Running stamina to 0 blocks sprinting until the bar refills to 40.

## Tuning

All gameplay constants are at the top of `src/MovementClient.client.lua`:
`speed` (`WALK_SPEED`, `SPRINT_SPEED`, `SLIDE_SPEED`, `SLIDE_END_SPEED`,
`CROUCH_SPEED`), timing/cost (`SLIDE_TIME`, `SLIDE_COOLDOWN`, `SLIDE_COST`,
`DRAIN_RATE`, `REGEN_RATE`, `JUMP_POWER`), camera (`BASE_FOV`, `SLIDE_CAMERA_DROP`,
`CROUCH_CAMERA_DROP`), stamina (`EXHAUST_RECOVER`, `EXHAUST_AT`), and the pose
tuning (`SLIDE_HIP_HEIGHT`, `SLIDE_*_PITCH`, `CROUCH_SINK`, `CROUCH_*_PITCH`).
For the crouch, `CROUCH_SINK` and the leg angles are balanced so the feet land on
the floor (verified by measuring foot height in Studio); change them together.
Change constants there, then run `python3 build.py`.

The spawn square box (24x24, top y=2) and a safety underlay below the terrain
are defined in `build.py`. Uneven terrain (flat clearing blending into noise
hills with a mountain rim), forest trees/rocks/bushes, the random-object climb
tower (64 random crates/barrels/chairs/tables/tires/rocks/bookshelves/washers/
mushrooms spiralling upward, rest checkpoints every 8 objects, finish pad at
the top ~326 studs), colours/materials and lighting are generated
at runtime by `MapSetup.server.lua`, so they appear in Play/published servers,
not in Edit. Forest placement uses a fixed seed (`Random.new(20261210)`) plus
`math.noise` heights — keep both deterministic if the layout should stay stable.
Gameplay is currently the climb: reach the finish at the top. Freedom rules —
the tower starts at ground level, checkpoints only record the `Stage` attribute
(they never teleport you or change your respawn point), falling to the ground
just lets you walk back and climb again, and death always respawns at the
initial spawn box. A height scoreboard (banner north of spawn + `leaderstats`
`Height`) ranks each player's max height reached on the tower.

## Environment notes

- Roblox does not officially support Linux.
- **Studio** runs through the Flatpak `org.vinegarhq.Vinegar` (Wine).
- **Player** runs through the Flatpak `org.vinegarhq.Sober` (Android client).
- Sober's keyboard controls can break in some games; the workaround is
  `"touch_mode": "fake-off"` in
  `~/.var/app/org.vinegarhq.Sober/config/sober/config.json`.
- Studio data lives in `~/.var/app/org.vinegarhq.Vinegar/`.
- **GUI automation gotcha:** a fullscreen game (here Counter-Strike 2) keeps a
  pointer/keyboard grab, so `xdotool` clicks and keys never reach the Studio
  window even when it is visible on the other monitor, and `windowactivate`
  does not stick. Close the game (or ask the user to) before driving Studio.
  A nested `Xephyr` display does not work either: without DRI3 Studio's D3D11
  init kills the X connection and the Wine process exits.
- `pkill -f RobloxStudioBeta` matches its own shell; use
  `pkill -f "[R]obloxStudioBeta"`.
- Screenshots: `import -window` returns tiled/corrupted pixels for large
  windows; `spectacle -b -n -f -o out.png` works. `ffmpeg -f x11grab
  -video_size 3840x2160 -i :0.0+3840,0` records the second monitor reliably.
- Launch Studio detached with `setsid -f`; a plain `&` makes the tool call hang.
- **Sandbox gotcha:** the Vinegar Flatpak only has filesystem access to
  `xdg-documents` and `xdg-pictures` (plus its own data dir). A place file
  anywhere else in `$HOME` is invisible to Studio, which silently opens a blank
  `Place1` instead. That is why this project lives under `~/Documents`. If you
  move it, either keep it under `~/Documents` or grant access with
  `sudo flatpak override --filesystem=/path org.vinegarhq.Vinegar`.

## Conventions

- Plain Luau, no external packages, no uploaded assets.
- Keep the game playable single-player and dependency-free.
- Do not add objectives or content the player did not ask for.

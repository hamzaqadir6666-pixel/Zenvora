# FINBOUND
### Four little lives. One enormous ocean.

An original, stylized 3D fish-adventure **development project for Godot 4.7.2**. Goldie, Puff, Razor and Skip follow spilled water from a pet shop to the sea.

**Release status: in development, not a finished commercial game.** The source implements a campaign framework and playable mechanics; it does not meet the full AAA/commercial-quality request yet. See [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) for exact scope, limitations and next work. Do not mistake automated event-logic tests for full campaign playtesting.

## Open and play

Open `project.godot` with Godot **4.7.2** and allow the built-in GLB, image and WAV importers to finish. Press F6 on `scenes/main.tscn` or F5. All source assets are included; no manual asset downloads or add-ons are required.

```sh
godot --editor --path FINBOUND
# Alternatively, from inside FINBOUND:
godot --path .
# Broad GPU compatibility / remote environments:
godot --path . --rendering-method gl_compatibility
```

Forward+ is the project default; Compatibility can be selected in Settings for the next launch. A command-line rendering-method argument takes priority. The water material works without screen-texture refraction or screen-space reflections. No claim of real fluid simulation is made: movement uses bounded water volumes with drag and currents, while the visible surface uses waves.

### Controls

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Swim / roll bowl | WASD | Left stick |
| Look | Mouse | Right stick |
| Rise | Space | A |
| Dive | Ctrl | B |
| Boost | Shift | Right trigger |
| Character ability | E | X |
| Switch reunited fish | Tab | Y |
| Pause / release cursor | Escape | Start |
| Return to checkpoint | R, or Pause menu | Pause menu |
| Read-only route diagnostics | F3 | Keyboard only |

- **Goldie:** momentum swimming; E near the surface launches a leap.
- **Puff:** E inflates/deflates. Inflation enlarges the model and collider, slows falling, and increases pushing impulse.
- **Razor:** E bites. Three bites near an amber rope gate open it.
- **Skip:** E near the surface launches; hold E in the air to glide. Combine rise and boost before launching.
- **Bowl sections:** WASD/left stick apply force and torque to the glass container. E releases the fish **only beside/in a water volume**. R returns to safety if stranded and resets an unsolved float puzzle.
- **Sluice puzzles:** use inflated Puff to push the wooden float onto the brass plate. Dive to the float's depth.
- Green rings are checkpoints. Amber gems are optional memories. Large amber rings lead to the next chapter once the mechanism is solved.

## Campaign

20 authored route descriptors across the pet store, Copper Lane, walled garden, river, coast and ocean. Briefings provide original story vignettes. Friends unlock at chapters 4, 8 and 12. Chapter selection unlocks as you progress. The final section brings the four fish together and triggers an ending screen.

Routes have different footprints, puzzle types and scenery palettes. Adjacent riverbanks are clipped to keep bends open, and currents blend across segment joins. Routes still share procedural canal construction; they are **not 20 commercially finished environments**. Current traversal balance needs hands-on QA.

## Save data

Godot's `user://finbound.json` stores progress, last safe checkpoint, fish unlocks, achievements, collected pearl IDs and settings. Common Windows location: `%APPDATA%/Godot/app_userdata/FINBOUND/`.

Writes use a temporary file followed by rename, and retain `finbound.json.bak`. A damaged JSON/version envelope falls back to the backup. Continue intentionally resumes at the last **safe ring**, not the exact mid-jump position. New Game asks before replacing progress. Renderer preference is kept in `user://renderer.cfg` and is applied on the next launch.

## Tests

```sh
godot --headless --path FINBOUND --editor --import --quit
python FINBOUND/tests/run_tests.py /path/to/godot
# Or static source checks only:
python FINBOUND/tests/verify_assets.py
```

The Python runner sets `FINBOUND_TEST_PROFILE` automatically, giving QA a separate hashed save filename so it cannot overwrite the normal campaign. Direct engine-script runs should also set that environment variable (or use a separate OS test profile / XDG_DATA_HOME). The final recorded run passes 168 headless integration checks, a real title Quit-button check, 20 physics-driven route traversals, and 77 static asset checks. The smoke suite constructs every chapter, drives swimming and bowl input, checks fish abilities, objective events, save/load and menu construction. The event-logic suite repositions the fish to isolate events. A separate traversal suite drives normal input through every route without repositioning the player or forcing puzzles open; it visits every checkpoint, rolls/exits bowls, pushes floats, bites gates and launches/lands across both glide gaps. This does not establish human usability, balance or artistic quality. See `documentation/QA.md` and generated `documentation/automated_results.json` when available.

## Windows export

`export_presets.cfg` includes the **Windows Desktop, x86_64** preset, embedded PCK and texture compression settings.

```sh
godot --headless --path FINBOUND --export-release "Windows Desktop" builds/windows/FINBOUND.exe
```

A matching Godot 4.7.2 Windows export template is required by the engine. A Windows executable is **not included in this development delivery**: GitHub's release-assets host is blocked in the development sandbox, preventing acquisition of the official export templates. This is a tooling blocker, not a completed export. The project source and all integrated game assets are included. Future work should acquire templates automatically in an unrestricted build runner and run a Windows smoke test before distribution.

## Layout

- `scripts/` — campaign data, fish mesh/animation, locomotion, world construction, UI, save, audio and orchestration.
- `scenes/main.tscn` — reusable script-driven main scene.
- `assets/models/kenney/` — acquired CC0 GLBs and their referenced palettes.
- `assets/models/original/` — original baked staghorn coral, sea fan, kelp and anemone GLBs.
- `assets/audio/` — original non-silent WAVs, generated offline.
- `assets/textures/` — original sand PBR maps.
- `shaders/` — water, fish scales and riverbed caustics.
- `tools/` — reproducible original asset generators; not required at runtime.
- `tests/` — integration, graceful shutdown, input-driven traversal and asset-integrity checks.
- `documentation/` — QA and third-party notices.

## Credits and rights

Kenney environment art, CC0. Original procedural characters, narrative, sound and materials created for FINBOUND. Godot Engine, MIT. See [ASSET_CREDITS.md](ASSET_CREDITS.md). No copyrighted I Am Fish content is included.

## Route diagnostics (F3)

F3 toggles a read-only developer overlay: cyan water-volume wireframes, green navigation corridors, amber player/bowl collider envelopes, and pink velocity/camera-cast lines. The panel reports velocity, oxygen, water state, checkpoint/sluice state and actual spring-arm distance. It works while paused and rebuilds after chapter changes. It never changes collisions, mission progress or saves. Frame rate here is a diagnostic reading, not a performance guarantee.

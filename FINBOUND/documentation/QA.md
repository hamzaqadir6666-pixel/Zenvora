# FINBOUND QA record

## Executed engine tests — PASS, with limited scope

The project was imported and executed using an actual **Godot Engine v4.7.2.stable.custom_build** compiled from the official `4.7.2-stable` source tag. It was not merely inspected with a linter.

Final run:

- **168 headless runtime integration checks: 168 passed, 0 failed.**
- **Actual title-screen Quit button test: passed**, graceful shutdown.
- **20 input-driven route traversals: 20 passed**, all checkpoints visited, all mechanisms solved normally, zero player repositioning, zero deaths.
- **77 source-asset integrity checks: 77 passed, 0 failed.**
- Final runtime suite logs contain **no script errors, engine errors, assertion failures, or shutdown leak warnings**.
- All GDScript files also pass grammar parsing.

Evidence:

- `automated_results.json` — individual runtime check names and outcomes.
- `runtime_smoke.log` — captured actual engine output.
- `quit_smoke.log` — actual menu button activation and exit.
- `traversal_results.json`, `traversal_smoke.log` — full input-driven route outcomes, simulated times, checkpoint and glide landing evidence.
- `asset_integrity_results.json` — static source checks.
- `asset_sha256.json` — source-asset hashes.

## Environment and important limits

Linux x86_64 sandbox, 2 CPU cores, approximately 4 GiB RAM. Official release binary/template downloads redirect to a blocked host. Godot 4.7.2 was therefore compiled from official source in approximately 29.5 minutes.

The test engine has display, renderer and native audio backends disabled. It runs physics and scene/game logic with headless/dummy drivers. **It cannot establish rendered quality, audible quality, performance on a real GPU, or Windows compatibility.** The editor import logs reported missing optional system-font/fontconfig support in this custom build; this does not occur in the final gameplay test logs, and the project uses Godot's bundled default UI font.

See BUILD_ENVIRONMENT.md for the exact engine-build configuration.

## What the 168 integration checks actually exercise

- Startup builds the real title screen.
- Collection, credits, chapter selection and settings menus construct without runtime errors.
- New-game briefing pauses and resumes gameplay.
- Swim input causes acceleration; velocity remains bounded.
- Water surface queries distinguish air from water; entry updates the wet state.
- All four original fish meshes construct.
- Puff's model and collider inflate/deflate; Skip's glide limits descent.
- A real SpringArm3D shape cast retracts the camera against a temporary wall.
- Fish collision stops downward movement through the riverbed.
- Rigid-body bowl creation, movement under input and exit.
- Three Razor bites open a gate.
- Float-on-plate mechanism activation and unsolved-float respawn recovery.
- Atomic save, load of progress/collectibles, corrupted-primary backup recovery.
- Continue restores the saved chapter and safe checkpoint.
- Master-volume change reaches AudioServer.
- F3 diagnostics build read-only geometry, hide correctly, and rebuild against the correct world in all 20 chapters.
- Every clipped bank mesh has finite, bounded vertices; all nine river/coast/ocean chapters place original submerged flora.
- Airborne/bowl goal contact cannot bypass the water exit requirement.
- QA save profiles select a separate filename; ordinary campaign save paths remain unchanged.
- Every chapter constructs, activates its checkpoint, registers a pearl and processes its completion event.
- Final objective opens the ending and grants the completion achievement.
- Audio resource bank/voice pool and keyboard/controller action registration.

**The event-logic tests deliberately reposition the player for checkpoint, puzzle and goal event checks. The separate traversal suite does not.** Passing these tests is not equivalent to traversing the campaign without assistance.

## Bugs found and fixed during actual execution

1. Fish fin material color could not be inferred from an untyped constant array. Added an explicit Color type; engine scripts now compile.
2. Audio project-setting key and custom-SceneTree initialization left only the Master bus. Corrected `audio/buses/default_bus_layout` and explicitly initialize the bus layout before applying settings.
3. JSON numeric arrays loaded as floats, causing strict Array membership/schema checks to reject saves. Validate numeric entries and normalize chapter/fish arrays to integers after load.
4. Relative DirAccess.copy source paths prevented backup creation. Use full `user://` paths.
5. Corruption recovery used a JSON convenience API that logged errors for expected damaged input. Use a JSON instance and check its parse status before accessing data.
6. Re-saving after a corrupt primary could overwrite the good backup with corrupt content. Copy only validated primary data to the backup.
7. Shutdown could exit before the dummy audio driver retired pending playbacks. Explicitly stop/clear voices and allow a short drain interval; both final suites shut down cleanly.
8. Unsolved float puzzles could leave their movable object far from the plate. Respawn now restores the float; the reset is covered by a runtime check.

## Reproduce

Import source assets once using a normal Godot 4.7.2 installation:

```sh
godot --headless --path FINBOUND --editor --import --quit
```

Then use an isolated test user-data profile:

```sh
XDG_DATA_HOME=/tmp/finbound-test python FINBOUND/tests/run_tests.py /path/to/godot
```

The runner streams output and fails immediately on script/engine errors, assertion failures or leak warnings. It enforces a process timeout, rejects stale reports and requires all 20 chapters in the traversal report. `FINBOUND_TEST_PROFILE` is set automatically, giving QA separate hashed save filenames on every platform; XDG_DATA_HOME is an optional extra isolation layer. Direct script invocations should set FINBOUND_TEST_PROFILE or use a separate test OS profile.

## Still not tested / release blockers

- Rendered appearance, water/glass shader appearance and transparency ordering, animation quality, lighting and real-world camera behaviour.
- Continuous human traversal of all 20 chapters, jump/glide/bowl balance, exploration depth and overall fun.
- Physical controller connection, analog deadzones, controller-only menu traversal and disconnection handling. Input registration is tested, not hardware.
- Listening tests, composition quality, loop/mix quality and device changes. WAV data and audio routing initialization are not listening tests.
- Windows executable export/execution, Windows fullscreen/resolution behaviour and ordinary-PC frame rates.
- Save permission failures, power-loss simulation and broad schema fuzzing; the suite covers normal save/load and a truncated primary.
- Every individual UI control activated in every resolution. Menu construction and an actual Quit button are covered; this is not exhaustive UI QA.

No commercial-readiness or frame-rate claim is supported by this report. The full requested game still needs substantial authored content, art, audio and hands-on QA.

## Continuation pass 2: input-driven route regression

`tests/traversal.gd` controls normal Input actions, uses the actual fish/bowl physics, and checks real campaign completion. It never assigns the player's position or velocity, calls an ability method directly, deletes a gate, moves a float directly, or sets a puzzle solved. Each chapter starts through the normal level lifecycle and skips only the story-card reading pause.

The controller uses known waypoints and movement equations, compensates for analog deadzones/current thrust, and holds ability pulses across the engine's next-physics-tick input edge. That is a regression controller, not evidence of human-friendly controls or a blind AI playthrough.

Coverage includes both bowl routes (roll and E exit), every checkpoint, three bite gates in later chapters plus the first gate, all three float puzzles using inflated Puff, and both glide launches with airborne and water-return observations. The final run completes all 20 routes in approximately 196 simulated seconds, with zero deaths. These are short route sections, **not evidence of 20 substantial commercial levels**.

The first traversal pass exposed intersecting banks blocking bends. Bank mesh triangles are now clipped against neighbouring corridor footprints before collision construction. It also exposed abrupt nearest-node currents and explosive frame-dependent float impulses. Currents now use nearest-segment projection with join blending; pushing is bounded by relative speed and scaled by the physics timestep. Float/plate placement uses the channel's local axes so puzzles are not pushed against the bank.

Additional evidence: all four original marine GLBs regenerate byte-for-byte from `tools/create_marine.py`. The 77 static checks include finite marine vertices, normal-vector lengths, triangle index bounds and all external image references. Visual appearance of the new coral, kelp, anemones and F3 overlay remains unreviewed because this engine build has no renderer.

# FINBOUND — development handoff

## Delivery classification

**In-development source project. Not a release candidate. Not AAA quality.** The full requested commercial-quality game cannot honestly be certified in this session. Working foundations must be continued, not replaced with another scaffold.

Engine target: **Godot 4.7.2 stable**, GDScript. The official source tag was verified from the Godot GitHub release API. Default renderer: Forward+, with user-selectable Compatibility on restart.

## Completed source implementation

These entries mean code/assets exist; only the QA report determines what was actually executed successfully. The final recorded run passes 168 headless integration checks, a real Quit-button shutdown test, 20 physics-driven route traversals, and 77 source-asset integrity checks. See documentation/QA.md and the generated test reports.

- Organized Godot project, main scene, Windows export preset, offline operation.
- 20 CC0 Kenney GLB files acquired automatically through GitHub; separate city/car palette textures; license and source inventory.
- Original four-fish geometry, articulated tail/fins, puffer spikes and piranha teeth. Procedural scale shader and state-driven fin movement.
- Momentum-based three-axis swimming, drag, currents, water/air transitions, dry-out/recovery, leap, inflation, bite and glide code.
- Rigid-body glass container with force/torque steering, contact sound, water flotation force, contextual exit and checkpoint recovery.
- Wave-surface shader, water-volume queries, caustic-style bed shading, original sand PBR maps, CPU bubble particles.
- Seeded scenery placement around 20 authored routes, six world palettes, static scenery collision and distance visibility.
- Briefings, objectives, pearl IDs, checkpoint rings, bite gates, movable float/plate puzzles, chapter transitions and ending event.
- Fish unlocks, switching, achievements, optional all-pearl objective and chapter selection.
- Title, confirm-new, continue, pause, chapter selection, fish collection, settings, credits and ending screens with keyboard/controller GUI focus.
- Save/load with temporary file, backup, basic validation and checkpoint persistence.
- Four quality options, resolution, fullscreen, shadow and AA toggles, master/music volume, shared mouse/stick sensitivity, Y inversion and renderer preference.
- Nine original non-silent synthesized audio files and fixed-size audio voice pool.
- Automated asset integrity checker and headless engine integration suite.

## Development stages

| Stage | State | Remaining |
|---|---|---|
| 1. Asset research/acquisition | Partial | Downloaded CC0 environment subset; major bespoke art categories still absent |
| 2. Project structure | Implemented | Split world/UI builder into additional reusable authored scenes as production grows |
| 3. Fish and movement | Partial | Refine model silhouettes, rigging, animation blending, collisions, control feel |
| 4. Water/containers | Partial | No volumetric fluid simulation, spilling, refractive glass, breakable glass or container variety |
| 5. Environments/levels | Partial | 20 route descriptors exist; not 20 substantial finished commercial levels |
| 6. Gameplay/progression | Partial | Current puzzle/event framework needs traversal QA, variety and balancing |
| 7. Animation/audio/UI/cinematics | Partial | Procedural animations, synthetic audio and story cards; no finished cinematics or professional sound pass |
| 8. Saves/settings/optimization | Partial | Implemented baseline; more corruption tests, performance measurement, controller remapping and hardware profiles needed |
| 9. Full QA | Not complete | See documentation/QA.md for precisely executed tests |
| 10. Final build | Blocked / not complete | Official binary/template host unavailable; no Windows build or Windows execution test |

## Known limitations / unresolved quality issues

1. Most world construction is still procedural canal geometry, not an art-directed open/semi-open world. Route footprints, lengths, palettes and puzzles differ, but substantial hand-authored level design is still required.
2. Fish are original ring-loft meshes with procedural articulation, not high-end skinned character assets. There is no full idle/turn/fall/death animation state machine or skeletal animation blending.
3. Original staghorn coral, sea fan, kelp and anemone meshes now replace the reused ocean bushes. They still need rendered art review, richer reef compositions, marine wildlife and caves. Pet-store customers, traffic AI, richer aquarium detail and many requested props remain absent.
4. Water is a bounded gameplay medium plus an animated surface, not realistic fluid displacement or free-surface simulation. Glass has alpha transparency, not physically accurate refraction. Containers do not break or spill.
5. No physical-controller, speaker/headphone, Vulkan, Windows, GPU-performance or rendered-image review has been completed unless explicitly recorded in QA.md.
6. Campaign event tests deliberately reposition the player to isolate events. The separate traversal suite now completes all 20 routes with input only, visits every checkpoint and solves the real mechanisms with zero deaths. It does not establish that these short routes are enjoyable, fair or substantial commercial levels. Its combined route time is about 196 simulated seconds; it skips reading time and optional exploration.
7. Some decorative models are included but unused. These are listed accurately in ASSET_CREDITS.md.
8. Quality presets change sample count, render scale, LOD threshold and shadow atlas, but require real GPU profiling. Compatibility renderer may ignore some upscale settings.
9. Settings expose fixed controller bindings and shared sensitivity/inversion, not a full remapping interface.
10. Audio is audible original synthesis, but not the requested professional ambience/foley/music catalogue. There are no finished wind, bird, traffic or cinematic mixing systems.
11. Story cards and final shoal follow behaviour are not opening/ending cinematic sequences.
12. Windows binary delivery is outstanding. Export preset alone is not a playable build.

## Files and architecture

- `project.godot`, `export_presets.cfg`, `scenes/main.tscn`.
- `scripts/game.gd`: lifecycle, input registration, story/progression events and checkpoint orchestration.
- `scripts/player.gd`: locomotion, fish abilities, bowl physics and third-person spring-arm camera.
- `scripts/fish_model.gd`: original mesh construction and procedural animation.
- `scripts/world.gd`: route geometry, water queries, static props, collectibles and puzzle objects.
- `scripts/campaign.gd`: all 20 authored routes, objectives and story vignettes.
- `scripts/interface.gd`: all menus, settings and HUD.
- `scripts/archive.gd`: versioned saves, backup recovery and graphics/audio preferences.
- `scripts/sound.gd`: resource bank, pooled effects and looping music/ambience.
- `scripts/diagnostics.gd`: read-only F3 water/corridor/collider/camera overlay.
- `shaders/`: water, scales, riverbed.
- `assets/`: source GLBs, palette/PBR maps and PCM audio.
- `tools/create_audio.py`, `tools/create_textures.py`, `tools/create_marine.py`: deterministic original-asset generators.
- `tests/smoke.gd`, `tests/quit_smoke.gd`, `tests/traversal.gd`, `tests/run_tests.py`, `tests/verify_assets.py`: runtime, graceful shutdown, error-enforcing runner and static integrity checks.
- `documentation/`: source-asset hashes, QA reports and engine notices.

## Exact next steps — preserve the existing work

1. Read QA.md and any generated automated_results.json. Run the recorded test commands on Godot 4.7.2 before changing gameplay. Fix any remaining parser/runtime errors first.
2. Run the game with Forward+ on a real desktop. Capture every chapter, review character silhouettes, lighting, collision bounds and camera obstruction. Correct the first chapter's gameplay feel before extending art.
3. Play all chapters without teleportation; record successful route times, deaths and puzzle solutions. Tune movement/boost/glide and bowl flotation against those measurements. Test the existing unsolved-float reset on R/respawn when the float is pushed away; extend mechanism recovery where needed.
4. Use the implemented F3 graphical diagnostics (water volumes, corridors, player/bowl collider, velocity and camera cast) to review diagonal joins, exposed land transitions and bowl entry/exit on a rendered desktop. Extend it to static prop collision inspection if needed.
5. Preserve campaign IDs, pearl IDs and save schema. Evolve routes and replace scenery incrementally; do not reset progress architecture or re-scaffold the project.
6. Convert major environmental compositions into authored reusable scenes; acquire or create the missing art categories with documented commercial-use licenses. Expand the newly integrated original coral/kelp compositions; do not reintroduce terrestrial bushes as coral.
7. Rig and animate the existing fish designs, add state blending, improve swimming/landing/biting expressions and test scale/collider consistency.
8. Add proper opening/ending cinematic camera tracks, brief character interactions, environmental storytelling and a professional sound/ambience pass.
9. Test with an actual Xbox-compatible controller, keyboard layouts, UI focus at each resolution, and low-end Windows hardware. Add remapping and proper per-device settings.
10. Expand save tests for truncated files, invalid schemas, permission failures and interrupted writes; add migration tests before changing schema.
11. In a runner with official release-host access, automatically fetch matching Windows export templates, export `Windows Desktop`, attach license notices, and execute a Windows smoke test. Do not label an unexecuted executable release-ready.
12. Conduct complete visual/audio/gameplay QA, performance profiling and bug triage. Only then prepare a release candidate.

## Tooling notes

Official release downloads redirect to `release-assets.githubusercontent.com`, which is blocked by the sandbox network allowlist. Native engine testing was enabled by compiling the verified Godot 4.7.2 source from `codeload.github.com`. Build tools and engine intermediates live in ignored `.tools/` at the repository root and are not game dependencies or deliverables. Rebuilding the game project does not require these tools when a normal Godot installation is available.

## Continuation pass 2 — completed and tested

- Kept all campaign IDs, pearl IDs, save schema and existing features. No project restart.
- Added an input-only traversal controller and machine-readable route reports. Initial execution exposed 13 stalled routes; after separating controller deadzone/input-edge issues from game defects, all 20 now complete.
- Fixed actual overlapping-bank collision at bends by clipping adjacent bank triangles against complete corridor footprints. Rendering and collision use the same resulting mesh. Per-chapter checks verify finite, bounded vertices.
- Fixed current direction selection: nearest segment projection plus continuous join blending, not nearest route node.
- Fixed frame-dependent explosive float pushing: bounded, relative-speed-aware impulses scaled by the physics timestep. Puzzle floats/plates are aligned to the local channel, not arbitrary world axes.
- Required players to land in water and leave the bowl before completing an exit, preventing airborne/bowl goal bypasses.
- Added the F3 read-only diagnostics overlay with shared line material and safe rebuild on level changes.
- Created four original baked marine GLBs, a restrained sway shader, riverbed-aware placement and geometry validation. Removed ocean-bush coral stand-ins. All four meshes regenerate byte-for-byte.
- Isolated automatic QA saves using `FINBOUND_TEST_PROFILE`; the normal `user://finbound.json` path and version-1 player saves remain compatible.
- Hardened the Python test runner with fail-fast streaming, process timeout, fresh-report validation, chapter coverage checks and a separate traversal log.
- Latest run: 168 integration checks, actual Quit shutdown, all 20 route traversals and 77 asset checks pass without runtime errors or leak warnings.

**Still outstanding:** authored substantial levels, rendered art/lighting review, human playtesting, proper cinematic sequences, deeper animation/audio production, physical-controller QA, GPU profiling and a Windows executable. The headless engine cannot certify these.

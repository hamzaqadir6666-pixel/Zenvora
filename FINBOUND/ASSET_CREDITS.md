# FINBOUND asset provenance

No I Am Fish assets, characters, level layouts, recordings or proprietary files are included.

## Downloaded environment models — Kenney / CC0

- **Creator:** Kenney, https://kenney.nl
- **License:** Creative Commons Zero 1.0 Universal (public-domain dedication), https://creativecommons.org/publicdomain/zero/1.0/
- **Attribution requirements:** None. Voluntary attribution is included in the in-game credits.
- **Acquisition source:** https://github.com/shorepine/kenney
- **Pinned source revision:** `3694c6879e487c108f55677be7dd2ca75b07cc3b`
- **License evidence:** `assets/models/kenney/LICENSE.txt`; `SOURCE_README.md` identifies the full library as Kenney CC0. The mirror's LICENSE.txt is labelled Castle Kit, while its repository README explicitly describes the library-wide CC0 provenance. No incompatible third-party assets were taken from elsewhere in the mirror.
- **Modifications:** Instance transforms, visibility distances, and placement in original environments. Files are otherwise unmodified.

Every row's source is `https://github.com/shorepine/kenney/blob/3694c6879e487c108f55677be7dd2ca75b07cc3b/3d/` followed by its path below.

| Asset name | Source path | Integrated use |
|---|---|---|
| Oak tree | nature/tree_oak.glb | Garden and river banks |
| Palm tree | nature/tree_palm.glb | Coast |
| Large rock A | nature/rock_largeA.glb | Garden and river |
| Large rock B | nature/rock_largeB.glb | Coast and ocean |
| Bush | nature/plant_bush.glb | City planting |
| Grass | nature/grass_large.glb | Available scenery asset; not currently placed |
| Red flower | nature/flower_redA.glb | Garden and river |
| Wood bridge | nature/bridge_wood.glb | River crossing scenery |
| Lily | nature/lily_large.glb | Available scenery asset; not currently placed |
| Canoe | nature/canoe.glb | River scenery |
| Log | nature/log.glb | Available scenery asset; not currently placed |
| Open bookcase | furniture/bookcaseOpen.glb | Store shelving |
| Table | furniture/table.glb | Store furniture |
| Chair | furniture/chair.glb | Available scenery asset; not currently placed |
| Potted plant | furniture/pottedPlant.glb | Store planting |
| Open cardboard box | furniture/cardboardBoxOpen.glb | Available scenery asset; not currently placed |
| Round floor lamp | furniture/lampRoundFloor.glb | Available scenery asset; not currently placed |
| Bench | furniture/bench.glb | Street furniture |
| Suburban building | city-suburban/building-type-a.glb | Street scenery |
| Sedan | car/sedan.glb | Parked vehicles |
| Suburban palette texture | city-suburban/Textures/colormap.png | Building's referenced palette |
| Car palette texture | car/Textures/colormap.png | Sedan's referenced palette |

All rows above share Kenney as creator, CC0 as license, and no mandatory attribution. The two `Textures` folders must remain separate: the two colormap images are not interchangeable.

## Original FINBOUND assets

| Asset | Source / author | License / attribution |
|---|---|---|
| Goldie, Puff, Razor, Skip character geometry | Original procedural ring-loft meshes and fins in `scripts/fish_model.gd`, created for this project | Project-original; no external attribution |
| Fish scale material | `shaders/scales.gdshader`, original project code | Project-original |
| Animated water and caustics | `shaders/water.gdshader`, `shaders/riverbed.gdshader`, original | Project-original |
| Riverbank geometry, bowl, mission markers | `scripts/world.gd`, `scripts/player.gd`, original | Project-original |
| Sand albedo, normal, roughness, AO | `tools/create_textures.py`, deterministic original synthesis | Project-original |
| Pearl, click, splash, bite, bubble, glass, completion sounds | `tools/create_audio.py`, original oscillator/noise synthesis; no sample-library content | Project-original |
| Tide Song and underwater ambience | Same generator; original composition and synthesis | Project-original |
| Staghorn coral | `assets/models/original/staghorn_coral.glb`, original `tools/create_marine.py` | Project-original; no external attribution |
| Sea fan | `assets/models/original/sea_fan.glb`, same original generator | Project-original; no external attribution |
| Ribbon kelp | `assets/models/original/ribbon_kelp.glb`, same original generator | Project-original; no external attribution |
| Tide anemone | `assets/models/original/tide_anemone.glb`, same original generator | Project-original; no external attribution |
| Marine sway material | `shaders/marine_sway.gdshader`, original | Project-original |
| Application fish icon | `assets/icon.svg`, original project vector drawing | Project-original |
| Story, level route data, UI | Original project work | Project-original |

Original assets have no third-party attribution obligation. No exclusive commercial-license claim is made about machine-assisted work. The repository owner may set a license for the original game source separately; no source-code license is implied by the CC0 scenery license.

## Engine

Godot Engine 4.7.2 — Juan Linietsky, Ariel Manzur and contributors, MIT. Source: https://github.com/godotengine/godot/tree/4.7.2-stable . Full engine MIT text is in `documentation/ENGINE_LICENSE.txt`; bundled library notices are in `documentation/GODOT_COPYRIGHT.txt`. These notices should accompany an eventual binary distribution.

## Explicitly not acquired / not claimed

There is no downloaded high-end animated fish rig, no bespoke aquarium art pack, no PBR library for every requested surface, and no licensed cinematic soundtrack. Fish models, animated poses, audio and sand maps are original procedural replacements. Several requested commercial-art categories remain absent; see `DEVELOPMENT_PROGRESS.md`.

## Marine-model production record

The four marine GLBs are self-contained, contain no external images/buffers, and are created with a dependency-free original tube-sweep/blade modelling workflow. They are not downloaded third-party coral. `tools/create_marine.py` regenerates every GLB byte-for-byte with a fixed seed. Each includes positions, normals, vertex pigments and triangle indices. The asset-integrity suite checks their finite geometry, normal lengths and index bounds. Coastal/ocean flora is placed on the riverbed with a clear central swimming lane. It has not received rendered artistic approval.

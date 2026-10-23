# Nexus Scout — Full + Mini, 23.10.2026

Both pilots now use modeled armor, articulated fingers, layered legs and boots, fasteners and a folded mantle. Each exported GLB has seven body slots, **29,220 triangles**, **16 joints**, ten materials and **Idle / Walk / Run**. Mini has a smaller body and a proportionally larger helmet. These are procedural development assets; physical-device and final art acceptance remain open.

| Full | Mini |
|:---:|:---:|
| ![Full GLB imported and rendered in Blender](../assets/models/previews/nexus-scout-full-pilot.png) | ![Mini GLB imported and rendered in Blender](../assets/models/previews/nexus-scout-mini-pilot.png) |

The GLBs embed 512-pixel photographic PBR maps for metal, cloth and leather from [CC0 sources](../assets/textures/physical/README.md). UVs, unit normals, tangents, skin weights and transform channels are exported by Blender. The material tint uses Blender's modern Mix node so the glTF exporter retains the base-color factor.

```bash
node scripts/generate-nexus-scout-pilot.mjs
node scripts/check-nexus-pilot.mjs
node tools/validate/validate-pilot.mjs
```

The Node entry point invokes [Blender generation](../tools/blender/build_scout_pilots.py) and preserves the existing manifest paths, rig names and clip order. [Shared character geometry](../tools/blender/character_geometry.py) also builds the Explorer. The earlier JavaScript blockout generator is archived as [generate-scout-blockout.mjs](../scripts/generate-scout-blockout.mjs) and writes only to ignored `build/scout-blockouts/`.

[Play Full](../client/play-glb.html?avatar=nexus-scout-full-pilot) · [Play Mini](../client/play-glb.html?avatar=nexus-scout-mini-pilot) · [Manifest](../data/character-pilot-models.json) · [Current QA](qa/PHYSICAL_ASSETS_2026-10-23.md)

Current validation includes byte-level rig/geometry/transform checks and Khronos **E0/W0**. Studio previews import the actual exported GLBs into Blender 4.3.2 and render with Cycles. Browser checks use headless Chromium/SwiftShader. These checks do not establish physical GPU performance, Android acceptance or a full Blender export round trip.

Facial animation, production weight painting, LODs, final anatomy and art direction remain open. The 100 Full/Mini concept pairs remain separately indexed 2D concepts. The two pilot entries retain `3d-pilot-not-game-ready`.

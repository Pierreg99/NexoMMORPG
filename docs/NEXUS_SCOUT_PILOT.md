# Nexus Scout — first Full + Mini 3D pilot (22.10.2026)

**Status:** Two **actual 3D glTF binary meshes** with custom full-body geometry, separate chibi proportions, joint rigs, PBR materials and three animation clips. Structural checks, Khronos **E0/W0** and headless Three.js rendering passed on **23.10.2026** after correcting cone normals and the skin scene hierarchy. **Physical desktop GPU, Blender and Android acceptance remain open**. **Not production-approved.**

## Files

- [Nexus Scout Full GLB](../assets/characters/pilot/nexus-scout-full-v1.glb)
- [Nexus Scout Mini GLB](../assets/characters/pilot/nexus-scout-mini-v1.glb)
- [Deterministic geometry generator](../scripts/generate-nexus-scout-pilot.mjs)
- [Pilot asset manifest](../data/character-pilot-models.json)
- [Binary/rig validator](../scripts/check-nexus-pilot.mjs)

## What is modeled

A bespoke stylized Nexus Scout in a high-collar shirt with gold embroidery and cyan technology, dark trousers, reflective neon boots, short dark hair, green eyes, a dragon-inspired pendant, asymmetrical back ornament and a companion drone. The full and mini meshes are **separate** handcrafted procedural compositions; the mini has a larger head, shorter limbs, own proportions and a compact layout, not a mere material recolor. Each model uses 16 skinned joints, 10 PBR materials, real mesh triangles, and **Idle / Walk / Run** animation tracks.

The models use deliberately stylized procedural surfaces and rigid/per-segment skinning for the first playable proof. **Human-quality smooth weight painting, detailed hair/body refinement, UV texturing, facial animation, LOD generation, licensing review and integration performance are future gates.**

## Try in game

```bash
node scripts/generate-nexus-scout-pilot.mjs
node scripts/check-nexus-pilot.mjs
python3 -m http.server 8000
```

Browse `http://localhost:8000/client/play-glb.html`. The character selector has options for **Nexus Scout Full 3D pilot** and **Nexus Scout Mini Chibi 3D pilot** from the supplemental pilot manifest. The default is Full and Neralyth as encounter dragon. All Three.js modules and textures are loaded locally; no CDN is needed.

## Acceptance not yet completed

- [x] 2 distinguishable full-body custom 3D mesh container files.
- [x] Real binary GLB2 geometry with 16-joint rigs.
- [x] Idle, Walk, Run animation channels.
- [x] Entry points integrated into the player GLB selector.
- [x] Khronos glTF Validator E0/W0 for both regenerated pilots (23.10.2026).
- [ ] Blender import/round-trip.
- [ ] Real Three.js GLTFLoader/AnimationMixer visual test on Desktop.
- [ ] Android test at 30/60 FPS profile, joint weights/deformation, memory leak check.
- [ ] Art director signoff / final production asset pipeline.

**Important:** The master 100+100 concept catalog still lists individual production skins as not-modeled. This pilot is indexed **separately** in the pilot manifest because it is not yet approved as a final skin release.

## QA-Abnahme nach Issue #23

[Reproduzierbare Abnahme und Evidenzvorlage](qa/NEXUS_SCOUT_ACCEPTANCE.md) · [Browser-Smoke-Skript](../tools/validate/pilot-browser-smoke.mjs). Diese Ergänzung ist Testinfrastruktur, **kein bereits bestandener Desktop-/Android-Test**. Der Status bleibt `3d-pilot-not-game-ready`.

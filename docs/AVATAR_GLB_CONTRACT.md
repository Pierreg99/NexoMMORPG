# Avatar GLB contract v0.1 — proposal

**Status (2026-10-22, branch `3d-models`): placeholder implemented.** `assets/models/nexo-explorer-01.glb` is a procedurally generated, rigged `nexo-humanoid-v1` placeholder (Blender 4.5 LTS, see `docs/ASSET_PIPELINE.md`). Bone names, slot meshes and clips are defined in `tools/blender/models.json`; the manifest lives at `assets/models/nexo-explorer-01.manifest.json`. It is not final art.

## Coordinate and rig conventions

- glTF 2.0 binary `.glb`, meters, Y up; the WebGL prototype's avatar faces -Z.
- Proposed rig family `nexo-humanoid-v1` with documented bind pose, stable bone names, compatible attachment transforms and consistent node names.
- First animation clip names: `Idle`, `Walk`, `Run`. Later: `Attack`, `Hit`, `Death`.
- Slots: `hair`, `head`, `torso`, `legs`, `boots`, `accessory`, `aura`.
- Use glTF PBR metallic-roughness; consider `KHR_materials_variants` for alternate materials. It does not automatically solve arbitrary clothing-mesh replacement.
- Cosmetics must not change hitboxes, damage, movement speed or combat visibility.

## Proposed future manifest

```json
{
  "schemaVersion": "0.1.0",
  "characterId": "nexo-explorer-01",
  "rigFamily": "nexo-humanoid-v1",
  "bodyAsset": "/assets/characters/nexo-explorer-01.glb",
  "animations": {"idle": "Idle", "walk": "Walk", "run": "Run"},
  "cosmeticSlots": ["hair", "head", "torso", "legs", "boots", "accessory", "aura"],
  "skinPreset": "nexus",
  "cosmeticOnly": true
}
```

The generated manifest uses `/assets/models/nexo-explorer-01.glb` (where the viewer loads from) instead of `/assets/characters/...`.

### nexo-humanoid-v1 bone names (implemented)

`root, pelvis, spine, chest, neck, head, shoulder_l/r, upperarm_l/r, lowerarm_l/r, hand_l/r, thigh_l/r, calf_l/r, foot_l/r` (20 bones; `_l` = character left = -X in glTF). Bind pose: A-pose. Slot meshes: `slot_hair, slot_head, slot_torso, slot_legs, slot_boots, slot_accessory, slot_aura`, all skinned to the same rig.

## Provisional performance budgets, not standards

| Metric | Desktop target | Mobile target |
|---|---|---|
| Visible hero triangles | up to 25k | up to 12k |
| Base hero materials | up to 4 | up to 3 |
| Texture atlas | 1–2k | up to 1k |
| Deform bones | up to 65 | up to 65 |
| Frame rate goal | 60 FPS | 30 FPS |

Targets require real-device measurements; lower quality settings, LODs and VFX controls may be needed.

## Definition of done for the first real avatar

- [ ] Original Blender source, rights and texture provenance documented
- [x] GLB validated with Khronos glTF Validator (placeholder, 0 errors / 0 warnings)
- [x] Three.js GLTFLoader imports it without errors (headless Chrome smoke test)
- [ ] AnimationMixer plays Idle / Walk / Run smoothly
- [ ] Four cosmetic variants switch without affecting stats or leaking GPU resources
- [ ] Mobile/desktop FPS, GPU memory and accessibility tested

**Primary references:** [glTF 2.0](https://registry.khronos.org/glTF/) · [glTF Validator](https://github.com/KhronosGroup/glTF-Validator) · [KHR_materials_variants](https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_materials_variants) · [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html) · [AnimationMixer](https://threejs.org/docs/pages/AnimationMixer.html)

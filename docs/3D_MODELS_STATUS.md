# 3D Models Implementation Status

Branch: `3d-models`

## Done
- Created `assets/models/` structure with README listing all required GLBs.
- Added `client/models-viewer.html` — Three.js + OrbitControls + GLTFLoader prototype that loads models from `assets/models/<id>.glb`.
- Viewer supports all 9 creatures + base explorer avatar.

- Blender pipeline: `tools/build_models.sh` (Blender 4.5.9 LTS headless) generates all 10 GLBs procedurally, validates them (Khronos glTF Validator + contract checks) and CI (`.github/workflows/build-models.yml`) repeats this and uploads the GLBs as an artifact.
- Viewer plays animation clips (clip selector, `?model=&clip=` URL parameters) and frames each model.
- **The GLBs are stylized placeholders, not artist-quality assets.**

## Next steps (for artist-quality models)
1. Model each creature in Blender following `docs/ASSET_PIPELINE.md`.
2. Export as GLB with proper rig and animations (Idle/Walk/Run minimum for avatar).
3. Drop files into `assets/models/`.
4. Open `client/models-viewer.html` (via local server) to validate.
5. Integrate loaded models into the main playable client (`client/index.html` or modularized version).

## Notes
Placeholder GLBs are present and load in the viewer. Replace them with artist-made exports that keep the same file names, rig bone names and clip names.
See `docs/AVATAR_GLB_CONTRACT.md` for avatar rig conventions and `data/dragons.json` for creature specs.

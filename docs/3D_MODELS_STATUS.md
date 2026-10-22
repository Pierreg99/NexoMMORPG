# 3D Models Implementation Status

Branch: `3d-models`

## Done
- Created `assets/models/` structure with README listing all required GLBs.
- Added `client/models-viewer.html` — Three.js + OrbitControls + GLTFLoader prototype that loads models from `assets/models/<id>.glb`.
- Viewer supports all 9 creatures + base explorer avatar.

## Next steps (for actual models)
1. Model each creature in Blender following `docs/ASSET_PIPELINE.md`.
2. Export as GLB with proper rig and animations (Idle/Walk/Run minimum for avatar).
3. Drop files into `assets/models/`.
4. Open `client/models-viewer.html` (via local server) to validate.
5. Integrate loaded models into the main playable client (`client/index.html` or modularized version).

## Notes
Actual binary GLB files are not yet present. The viewer is ready to load them as soon as they are added.
See `docs/AVATAR_GLB_CONTRACT.md` for avatar rig conventions and `data/dragons.json` for creature specs.

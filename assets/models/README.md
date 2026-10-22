# 3D Models Directory

This directory holds the game-ready GLB assets for NexoMMORPG.

## Required Models

### Characters
- `nexo-explorer-01.glb` — Base humanoid avatar (rig: nexo-humanoid-v1)
  - Animations: Idle, Walk, Run
  - Slots: hair, head, torso, legs, boots, accessory, aura

### Creatures (from data/dragons.json)
- `neralyth.glb` — Neralyth, Tideweaver (water dragon)
- `pyrax.glb` — Pyrax, Ashwing (fire dragon)
- `cryovar.glb` — Cryovar, Frosthorn (ice dragon)
- `sylvara.glb` — Sylvara, Rootkeeper (nature dragon)
- `nocthyr.glb` — Nocthyr, Duskscale (shadow dragon)
- `voltaryn.glb` — Voltaryn, Stormpiercer (storm dragon)
- `astraeon.glb` — Astraeon, Starwarden (astral dragon, boss)
- `terragon.glb` — Terragon, Stoneback (earth dragon)
- `nyxflame.glb` — Nyxflame, Neon Phoenix (soulfire phoenix)

## Conventions
- glTF 2.0 binary (.glb)
- Y-up, meters
- Embedded textures preferred
- See docs/ASSET_PIPELINE.md and docs/AVATAR_GLB_CONTRACT.md

Place exported GLB files here. The client prototype will load them via Three.js GLTFLoader.

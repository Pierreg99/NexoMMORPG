# Concept Art References — 3d-models branch

Generated original concept art (2D PNG/JPG) for use as modeling reference. These are **not** GLB files.

## Core set (committed as reference list)
- `nexus-scout.png` — Nexus Scout / Explorer (cyan-blue)
- `neralyth.png` — Neralyth, Tideweaver
- `pyrax.png` — Pyrax, Ashwing
- `cryovar.png` — Cryovar, Frosthorn
- `sylvara.png` — Sylvara, Rootkeeper
- `nocthyr.png` — Nocthyr, Duskscale
- `voltaryn.png` — Voltaryn, Stormpiercer
- `nyxflame.png` — Nyxflame, Neon Phoenix
- `ember-warden.png` — Ember Warden skin concept
- `tide-mystic.png` — Tide Mystic skin concept
- `shadow-seeker.png` — Shadow Seeker skin concept
- `terragon.png` — Terragon, Stoneback

Style: solemn, luminous, geometric. Matches docs/ASSET_PIPELINE.md and data/dragons.json + character-skins-v1.json palettes.

## 100-skin factory
The full 100 full + 100 mini briefs live in `data/character-skins-v1.json` (on the skin-factory branch). Generating and committing all 200 high-resolution concept images in one pass exceeds practical batch limits of the current tooling. 

Recommended next step: use the JSON briefs + the prompts already stored in that file to drive an external batch image generation or Blender concept stage, then drop the results into `assets/models/concepts/` or `assets/characters/skins/concepts/`.

Place final game-ready GLBs in `assets/models/` so `client/models-viewer.html` can load them.

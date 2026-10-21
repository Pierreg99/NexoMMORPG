# Character skin research brief · 22 October 2026

> **Interim notes — not the final Deep Research report.** Facts below are verified from the GitHub branch. Future architecture, dates and designs are proposals.

## Verified implementation

The standalone `client/index.html` is a WebGL 2 blockout with avatar movement, orbit camera, four **hard-coded cosmetic palettes**, and mobile touch controls. There are **no rigged GLB characters, imported dragons or multiplayer services**. The new `assets/characters/skin-concepts.svg` contains original **2D vector costume sketches**; `data/character-skins.json` is a proposed catalog, not yet loaded at runtime.

## Technical recommendation

Keep the standalone demo as a no-install fallback. For P1, evaluate **TypeScript + Vite + Three.js**, split rendering/input/camera/avatar/loading into modules, and integrate a small original Blender-exported GLB through `GLTFLoader` and `AnimationMixer`. Validate the file with Khronos glTF Validator. Compare with native engines only if target platforms require them. Cosmetics should remain visual-only; eventual server must validate identity, inventory and purchase state.

## Twelve distinct skin concepts (only first four have 2D sketches)

| Skin | Biome | Silhouette | Colors | Stage |
|---|---|---|---|---|
| Nexus Scout | Auralis Basin | Explorer jacket | Cyan/navy/silver | Prototype palette |
| Ember Warden | Emberforge Range | Heavy shoulders | Red/charcoal/amber | Prototype palette |
| Tide Mystic | Tideglass Isles | Flowing cloak | Aqua/violet/pearl | Prototype palette |
| Shadow Seeker | Umbral Mire | Hood and mask | Violet/anthracite/magenta | Prototype palette |
| Frostspire Sentinel | Frostspire Peaks | Crystal pauldrons | Ice white/indigo | Concept |
| Verdant Rootbinder | Verdant Canopy | Leaf mantle | Moss/gold | Concept |
| Sunscar Stormrunner | Sunscar Expanse | Wind scarf | Sand/teal/yellow | Concept |
| Astral Cartographer | Celestial Reaches | Star-map cape | Midnight/gold | Concept |
| Terragon Stonekeeper | Auralis Basin | Stone plate armor | Slate/copper | Concept |
| Tideglass Coral Dancer | Tideglass Isles | Shell trim | Coral/seafoam | Concept |
| Emberforge Ash Alchemist | Emberforge Range | Utility satchel | Obsidian/orange | Concept |
| Umbral Lantern Bearer | Umbral Mire | Floating lantern | Plum/silver | Concept |

Rarity, unlocks, rarity effects and monetization are **not implemented or approved**. Never use color as the only cue for identity.

## Roadmap with evidence gates

| Target | Deliverable | Acceptance |
|---|---|---|
| Today | Four original vector concepts, data catalog, CI syntax test | Committed, check passes |
| 7 days | Browser/WebGL 2 desktop + Android test | Real screenshots and controls work |
| 30 days | Modular TS/Vite/Three.js client with one rigged GLB | Idle/Walk/Run tested |
| 90 days | Local Auralis vertical slice with first dragon GLB | Encounter, basic reward, local save |
| Later | 2–4-player authoritative co-op | Reproducible server/client test |

Dependencies: [Issue #1](https://github.com/Pierreg99/NexoMMORPG/issues/1) → [Issue #7](https://github.com/Pierreg99/NexoMMORPG/issues/7) → first dragon prototype → local slice → online. The above relative issue links are descriptive and may be replaced by full repository URLs.

## Risks

Browser/WebGL support must be tested on real hardware; asset rights must be documented; avoid performance assumptions; network clients must not authoritatively determine rewards or purchases; protect readability with non-color cues and reduced VFX.

**Sources:** [Khronos glTF 2.0](https://registry.khronos.org/glTF/) · [KHR_materials_variants](https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_materials_variants) · [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html) · [AnimationMixer](https://threejs.org/docs/pages/AnimationMixer.html) · [OWASP WebSocket Security](https://cheatsheetseries.owasp.org/cheatsheets/WebSocket_Security_Cheat_Sheet.html)

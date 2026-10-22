# Skin Factory — 100 Full + 100 Mini

**Designstand: 22.10.2026.** Es existieren **200 individuelle 2D-SVG-Skizzen**, 10 Kollektionsgrafiken und ein visueller Index. **Keine 200 fertig animierten, modellierten GLBs.**

![Visualisierte 100 Skinpaare](../assets/characters/skin-100-mini-100-overview.svg)

## Kollektionen

| IDs | Reihe | Full | Mini |
|---|---|---:|---:|
| 001–010 | Nexus Origins | 10 | 10 |
| 011–020 | Artisans of Nexo | 10 | 10 |
| 021–030 | Biome Wardens | 10 | 10 |
| 031–040 | Wildbound Scouts | 10 | 10 |
| 041–050 | Dragonbound Relics | 10 | 10 |
| 051–060 | Phoenixbound Legends | 10 | 10 |
| 061–070 | Moon and Ether | 10 | 10 |
| 071–080 | Royal Factions | 10 | 10 |
| 081–090 | Seasonal Nexo | 10 | 10 |
| 091–100 | Prestige Nexus | 10 | 10 |

## Zentrale Daten

[JSON-Katalog](../data/character-skins-v1.json) und [CSV](../data/character-skins-v1.csv) enthalten Name, eindeutige IDs, Biome, Silhouette, Materialien, vier HEX-Farben, Mini-ID, separate Full-/Mini-Prompts, Dateipfade, Rig-Familien, Rechteprüfhinweis und **`modelStatus: "not-modeled"`**.

Einzelgrafiken: [Full](../assets/characters/skins/concepts/) · [Mini](../assets/characters/skins/mini/) · [Kontaktbögen](../assets/characters/contact-sheets/).

## Technische GLB-Blockouts

[Humanoid](../assets/characters/base/nexo-humanoid-v1-blockout.glb) · [Mini](../assets/characters/base/nexo-mini-v1-blockout.glb) · [Generator](../scripts/generate-blockout-glb.mjs).

Beide **echten binären glTF-2.0-Container** sind einfache prozedurale 7-Joint-Primitive mit drei Clipnamen. Weder Viewer-Kompatibilität noch Deformationsqualität wurden extern bestätigt.

## Produktionsworkflow

```mermaid
flowchart LR
  A["100 + 100 SVG-Konzeptgrafiken"] --> B["Originalität + Rechte freigeben"]
  B --> C["Humanoid & Mini Masterrig"]
  C --> D["Retopo, UV, PBR, Weight Paint"]
  D --> E["GLB-Export + glTF Validator"]
  E --> F["3D-Viewer & Animations-Test"]
  F --> G["GPU / LOD / Mobil-Geräteprofil"]
  G --> H["12 Pilot-Skinpaare"]
  H --> I["Restliche 88 Skinpaare"]
```

**Freigabegates:** eigenständige Silhouette und lesbare Minis bei 128px, keine Pay-to-win-Werte, korrektes Rig, Animator, Materials/Textures, glTF Validator, Runtime-Smoke-Test, Lizenzdokumentation. Farbe allein darf kein einziges Unterscheidungssignal sein.

**Technische Quellen:** [Khronos glTF](https://registry.khronos.org/glTF/) · [glTF Validator](https://github.com/KhronosGroup/glTF-Validator) · [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html).

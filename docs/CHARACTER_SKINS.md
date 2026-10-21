# 🧑‍🚀 Charakter-Skins und Avatar-System – NexoMMORPG

**Stand: 22. Oktober 2026.** Recherchebasiertes Konzept mit erstem funktionalen Skin-Auswahl-Prototyp in `client/index.html`. Die vier Skins ändern aktuell **Farben einer prozeduralen WebGL-Figur**, noch keine geriggten GLB-Modelle.

## Designziele

- **Identität ohne Pay-to-win:** Kosmetik verändert niemals Kampfstatistiken, Trefferzonen oder Speed.
- **Klares Gameplay-Readability:** Silhouette, Klassenrolle, verbündete/feindliche Fraktion und Hit-Feedback dürfen nicht unter Neon-Effekten verschwinden.
- **Zugänglichkeit:** Farben nicht als einzige Erkennungsmerkmale; hohe Kontraste, reduzierte VFX-Einstellung, Farbsicht-Tests.
- **Modularität:** Körper, Haare, Kleidung, Rüstung, Schmuck und Effekte möglichst unabhängige Slots, aber innerhalb eines kompatiblen Avatar-Rigs.
- **Unisex- und Körper-Vielfalt** durch kuratierte Silhouetten und Rig-Varianten statt enge Geschlechtsklassen.
- **IP-Hygiene:** individuelle Designs, dokumentierte Herkunft und Nutzungsrechte, keine Kopien bekannter Spiele-/Anime-Figuren.

## Erster Skin-Katalog

| Skin-ID | Name | Palette | Stil / Biome | MVP-Status |
|---|---|---|---|---|
| `nexus` | Nexus Scout | Cyan, Dunkelblau, Silber | Forscher / Auralis | Prozedurale Farbumstellung |
| `ember` | Ember Warden | Karminrot, Kohle, Bernstein | Vulkan-Expedition | Prozedurale Farbumstellung |
| `tide` | Tide Mystic | Aquablau, Violett, Perlmutt | Tideglass / Wassermagie | Prozedurale Farbumstellung |
| `shade` | Shadow Seeker | Flieder, Anthrazit, Magenta | Umbral / Tarnung | Prozedurale Farbumstellung |

## Research: Architekturentscheidung

- **Kurzfristig**: Materialfarben zur Laufzeit ändern. Keine zusätzlichen Mesh-Downloads für vier Prototyp-Skins.
- **Mittel-/Langfristig**: Kuratierte vollständige Material-Presets können über `KHR_materials_variants` direkt innerhalb einer glTF-Datei beschrieben werden. Die Khronos-Erweiterung ist ratifiziert, aber die konkrete Runtime-Integration und Unterstützung im gewählten Loader **müssen gesondert getestet werden**. [Spezifikation](https://github.com/KhronosGroup/glTF/blob/main/extensions/2.0/Khronos/KHR_materials_variants/README.md).
- **Kleidung / Körperformen**: Gesonderte Mesh-Slots, Skeleton-Kompatibilität, kombinierbare Presets; für körperformbezogene Anpassungen Morph Targets optional.
- **Runtime**: glTF/GLB transportiert Mesh, Nodes, Skins und Animationen. [Khronos Überblick](https://www.khronos.org/gltf/).
- **Web-Integration**: Für komplexe GLB-Modelle später Three.js mit GLTFLoader und AnimationMixer; die heutige Demo verwendet absichtlich keinerlei externen Paket-Download. [Three.js Installation](https://threejs.org/manual/pages/installation.html) · [GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html).

## Asset-Vertrag v0.1 (geplant)

```json
{
  "characterId": "nexo-explorer-01",
  "rigFamily": "nexo-humanoid-v1",
  "bodyAsset": "/assets/characters/base-explorer.glb",
  "cosmeticSlots": ["hair", "head", "torso", "legs", "boots", "accessory", "aura"],
  "skinPreset": "tide",
  "statsAffectedByCosmetics": false
}
```

Felder dienen der Schnittstellendefinition, **nicht** als bereits existierende Modelle.

## Qualitätsgates für die erste echte GLB-Avatarversion

- [ ] Einheitliche Einheiten / Vorwärtsachse / Bind-Pose
- [ ] Retopologie, UV-Atlas, PBR-Materialien
- [ ] Animationen: Idle, Walk, Run, Attack, Hit, Death
- [ ] 4 Skins wechseln ohne Neuladen des gesamten Avatar-Assets, sofern technisch sinnvoll
- [ ] Keine Texture-Leaks bei Materialwechseln
- [ ] Mobile-Profiling: Speicherbudget, GPU-Zeit, Texturgröße
- [ ] Rechte und Herkunft jedes Assets dokumentiert
- [ ] Durchgespielter Web-Viewer-Test mit echten GLB-Dateien


## Originales Designboard und erweiterte Planung

![Vier originale 2D-Charakterentwürfe](../assets/characters/skin-concepts.svg)

Dies ist **zweidimensionale Vektorkonzeptkunst**, keine spielbare GLB-Datei. Der neue [Skin-Datenkatalog](../data/character-skins.json) beschreibt vier Farbpaletten; die Demo enthält noch hardcodierte Paletten, deren IDs der statische CI-Smoke-Test abgleicht. Acht zusätzliche vorgeschlagene Designs und die technische Einordnung stehen im [Forschungszwischenstand](RESEARCH_AVATARS_2026-10-22.md). Der [GLB-Assetvertrag](AVATAR_GLB_CONTRACT.md) definiert Anforderungen für die spätere Avatar-Implementierung.

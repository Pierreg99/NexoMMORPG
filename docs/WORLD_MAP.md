# 🗺️ Weltkarte und Regionsdesign

![Nexo Konzeptkarte](../assets/world/nexo-world-map.svg)

## Zweck und Verbindlichkeit

Die Karte ist **Konzeptgrafik, kein Level-Export und keine georeferenzierte Karte**. Routen, Landmarken und Marker sind Entwürfe. Acht begehbare 3D-Szenen sind im [Spiel](../client/play-glb.html) auswählbar. Auralis enthält eine lokale Quest; die sieben weiteren Biome besitzen deterministische Höhenfelder und einfache Kollisionen. Geplante Landmarken, Portalrouten, Navmesh und Streaming-Chunks sind noch nicht umgesetzt.

## Regionen

| Region / Slug | Element | Spielrolle | POI | Bewohner | Priorität |
|---|---|---|---|---|---|
| Auralis Basin / `auralis` | Nexus | Einstieg / Hub | Portal Plaza, Whisperwood Trail | Terragon | **P1 – einzige MVP-Region** |
| Tideglass Isles / `tideglass` | Wasser | Küstenquestkette | Coral Shrine, Moon Pool | Neralyth | P3/P4 |
| Emberforge Range / `emberforge` | Feuer | Event / Vulkanboss | Ash Cathedral, Flame Gate | Pyrax, Nyxflame | P4 |
| Frostspire Peaks / `frostspire` | Frost | Höhlen / Ausdauer | Glacial Observatory | Cryovar | P4 |
| Verdant Canopy / `verdant` | Natur | Bewahrermissionen | Heartroot Grove | Sylvara | P4 |
| Umbral Mire / `umbral` | Schatten | Nebel / Dungeon | Mirror Marsh | Nocthyr | P4 |
| Sunscar Expanse / `sunscar` | Sturm | Karawanen / Trials | Thunder Spire | Voltaryn | P4+ |
| Celestial Reaches / `celestial` | Astral | späteres Endgame | Starfall Observatory | Astraeon | P5+ |

## Beabsichtigter Einstieg

```mermaid
flowchart LR
  H["Auralis / Hub"] --> T["Drachen-Spuren finden"]
  T --> B["Terragon-Arena"]
  B --> L["Loot + neuer Kodex-Eintrag"]
  L --> H
  H -. "später" .-> W["Tideglass Isles"]
  W -. "später" .-> F["Emberforge Range"]
```

### Worldbuilding-Regeln

- Große Gebiete zunächst durch **instanzierte Portale** verbinden statt durch eine riesige nahtlose MMO-Karte.
- Kartenstruktur als Daten: `regionId`, `entrances`, `spawnRules`, `levelRange`, `encounters`, `artStyle`.
- Biome unterscheiden sich in Farbe, Silhouette, Ressourcen, Navigationsregeln und Begegnungsarten.
- Weltboss-Positionen erst festlegen, wenn Netzwerk-/Serverlast und Raid-Frequenz getestet sind.
- Karten-Icons und Wege müssen in kleiner Darstellung lesbar bleiben.
- **Nicht mit Realtime-Kartendiensten verwechseln**: diese SVG ist eine interne Fantasy-Weltkarte.

## Weitere Levelarbeit

Die begehbaren Landschaften benötigen als nächste Produktionsschritte gestaltete Orte, Wege, Begegnungen und Übergänge. Die aktuellen Höhenfelder stehen in `client/logic/regionTerrain.mjs`; der WebGL-Aufbau liegt in `client/graphics/biomeEnvironment.mjs`. Auralis behält seine bestehende Gelände- und Questlogik.


## Interaktive Visualisierung der vorhandenen Assets

[Asset Atlas](../client/asset-atlas.html) nutzt die Original-SVG-Karte mit acht anklickbaren Regionen. Gefilterte GLBs und Full-/Mini-Sketches stammen aus den vorhandenen Katalogen, Bewohner-Zuordnungen aus diesem Worldbuilding-Dokument. Dies ist **kein** Terrain-Editor, keine echte MMO-Karte und kein Nachweis funktionierender Spawns.

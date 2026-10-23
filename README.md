<div align="center">

# NEXO MMORPG

**Drachen, acht Landschaften und eine Welt im Aufbau.**

Ein Fantasy-RPG-Prototyp im Browser: detaillierte 3D-Figuren, fotografische Oberflächen und eine Grafik, die sich für kleinere Geräte reduzieren lässt.

![Auralis – tatsächliche Aufnahme aus dem WebGL-Spiel](assets/previews/world/auralis.png)

[Spiel starten](client/index.html) · [Regionen erkunden](client/asset-atlas.html) · [3D-Modelle ansehen](client/models-viewer.html?model=nexus-scout-full-pilot) · [Items ansehen](client/models-viewer.html?category=item)

</div>

## Starten

```bash
git clone https://github.com/Pierreg99/NexoMMORPG.git
cd NexoMMORPG
python3 -m http.server 8000
```

Öffne **http://localhost:8000/client/**. Das Spiel lädt Three.js und sämtliche Assets lokal. Für ES-Module und GLB-Dateien wird der HTTP-Server benötigt.

**WASD / Pfeile** bewegen die Figur, **Shift** sprintet, **E** interagiert. Mausziehen oder Touch dreht die Kamera. **H** öffnet den Fotomodus, **Esc** zeigt die Oberfläche wieder. Auf Handys stehen Bildschirmtasten bereit. Region, Avatar, Drache, Lichtstimmung und Grafikqualität lassen sich im Spiel wechseln.

| Grafikprofil | Vorgesehen für | Darstellung |
|---|---|---|
| Cinematic | Leistungsfähiger PC/Laptop | HDR, Umgebungsreflexionen, Schatten, SSAO, Bloom, dichte Vegetation |
| Ausgewogen | Laptop | Weniger Vegetation und kleinere Schatten, Bloom ohne SSAO |
| Performance · Mobil | Kleine Geräte | Geringere Auflösung und Vegetation, ohne Schatten und Nachbearbeitung |

Qualität und reduzierte Bewegung werden lokal gespeichert. Software-WebGL verwendet zusätzlich vereinfachte Materialien. Physische Desktop- und Handy-Performance ist noch nicht abgenommen.

## Acht begehbare Landschaften

Auralis bietet die lokale Quest **Erster Kontakt**: Drache ansprechen, drei Nexus-Splitter sammeln und einmalig 25 Essenz erhalten. Position, Quest und Inventar werden lokal gespeichert. Die sieben weiteren Regionen sind erkundbare Landschaften mit eigenen Höhenfeldern, Oberflächen, Felsen, Vegetation oder Wasser. Sie teilen sich noch keine zusammenhängende Spielwelt und enthalten noch keine eigenen Quests. Ihr Besuch überschreibt den Auralis-Spielstand nicht.

Die folgenden Bilder sind Browseraufnahmen der implementierten Szenen. Die [schematische Weltkarte](assets/world/nexo-world-map.svg) und die Kontaktbögen im Atlas bleiben Worldbuilding-Konzepte.

| Frostspire Peaks | Emberforge Range |
|:---:|:---:|
| [![Schnee, Granit und Eisspitzen](assets/previews/world/frostspire.png)](client/play-glb.html?region=frostspire) | [![Basalt und Lava](assets/previews/world/emberforge.png)](client/play-glb.html?region=emberforge) |
| Tideglass Isles | Verdant Canopy |
| [![Sandküste und Wasser](assets/previews/world/tideglass.png)](client/play-glb.html?region=tideglass) | [![Dichter Nadelwald](assets/previews/world/verdant.png)](client/play-glb.html?region=verdant) |
| Umbral Mire | Sunscar Expanse |
| [![Moor und kahle Stämme](assets/previews/world/umbral.png)](client/play-glb.html?region=umbral) | [![Dünen und Sandstein](assets/previews/world/sunscar.png)](client/play-glb.html?region=sunscar) |
| Celestial Reaches | Auralis Basin |
| [![Steinhochland und Quarzkristalle](assets/previews/world/celestial.png)](client/play-glb.html?region=celestial) | [![Startgebiet am Nexus](assets/previews/world/auralis.png)](client/play-glb.html?region=auralis) |

## Figuren und Drachen

Die Figuren besitzen geformte Rüstungsschichten, separate Finger, Stiefelprofile, Verschlüsse und einen gefalteten Umhang. Metall, Stoff und Leder verwenden eingebettete fotografische PBR-Texturen. Die beiden Nexus Scouts haben jeweils **16 Gelenke** und **Idle, Walk und Run**; Explorer und Drachen behalten ihre bestehenden Rigs, Clips und Sockets. Dorsalschuppen, Brauen und Zähne ergänzen die Drachengeometrie.

| Nexus Scout · Full | Nexus Scout · Mini | Neralyth |
|:---:|:---:|:---:|
| [![Full Scout aus der ausgelieferten GLB](assets/models/previews/nexus-scout-full-pilot.png)](client/models-viewer.html?model=nexus-scout-full-pilot) | [![Mini Scout aus der ausgelieferten GLB](assets/models/previews/nexus-scout-mini-pilot.png)](client/models-viewer.html?model=nexus-scout-mini-pilot) | [![Wasserdrache aus der ausgelieferten GLB](assets/models/previews/neralyth.png)](client/models-viewer.html?model=neralyth) |

Das sind detailliertere prozedurale Modelle mit realistischeren Materialien. Fotorealistische Anatomie, Gesichtsmimik und eine Art-Abnahme auf AAA-Niveau bleiben weitere Produktionsarbeit. Die **100 Full- und 100 Mini-Skinzeichnungen** sind weiterhin [2D-Konzepte](docs/SKIN_FACTORY.md); sie sind nicht als 200 individuelle 3D-Outfits umgesetzt.

## Gegenstände

Alle elf Item-GLBs sind im [Materialstudio](client/models-viewer.html?category=item) einzeln drehbar. Modellierte Nieten, Fassungen, Schnürungen, Platten und Kettenglieder ergänzen die Oberflächen. Glas und Flüssigkeiten verwenden physikalische Transmission. Die Abbildungen hier sind Blender-Studiobilder der exportierten GLBs.

| Helm | Brustpanzer | Schild | Trank |
|:---:|:---:|:---:|:---:|
| [![Helm](assets/models/previews/item-helmet.png)](client/models-viewer.html?model=item-helmet) | [![Brustpanzer](assets/models/previews/item-chestplate.png)](client/models-viewer.html?model=item-chestplate) | [![Schild](assets/models/previews/item-shield.png)](client/models-viewer.html?model=item-shield) | [![Trank](assets/models/previews/item-potion.png)](client/models-viewer.html?model=item-potion) |

Außerdem vorhanden: Handschuhe, Stiefel, Nahrung, Schriftrolle, Kristall, Amulett und Artefakt. Kisten, Lagerfeuer, Laterne, Truhe und Wegweiser stehen als echte GLB-Props im Auralis-Level; die Quest-Splitter verwenden das Kristallmodell. Ausrüsten und ein vollständiges Gegenstandssystem sind noch offen.

## Assets und Entwicklung

Der [Hauptkatalog](assets/models/catalog.json) führt **40 Modelle**, davon vier archivierte Blocky-Varianten. Dazu kommen zwei detaillierte Scout-Piloten und zwei generische Rig-Blockouts: **44 GLB-Dateien** insgesamt. Der Viewer lädt die 42 Katalog- und Pilotmodelle. Spiel und Studio verwenden eine gemeinsame Renderpipeline mit ACES, FXAA und umschaltbaren Effekten.

Die Blender-Skripte erzeugen die Geometrie, Rigs, UVs, Normalen, Tangenten und Animationen reproduzierbar. Sie benötigen Blender 4.3 oder neuer; geprüfte Exporte stammen aus 4.3.2. Die fotografischen Originale und ihre Prüfsummen liegen lokal: [Landschaft](assets/textures/auralis/README.md), [Metall, Stoff, Leder und Biome](assets/textures/physical/README.md), jeweils **CC0**. Three.js ist lokal unter MIT vendort.

```bash
# Modelle und Piloten neu erzeugen
blender --background --factory-startup --python tools/blender/build_models.py -- --repo .
node scripts/generate-nexus-scout-pilot.mjs

# Tatsächliche GLBs im Blender-Studio fotografieren
blender --background --factory-startup --python tools/blender/render_previews.py -- \
  --repo . --include-pilots --size 384 --samples 32

# Struktur, glTF und Spielregeln prüfen
(cd tools/validate && npm ci)
node tools/validate/validate-models.mjs --catalog assets/models/catalog.json --report assets/models/models-report.json
node tools/validate/validate-pilot.mjs
node scripts/check-nexus-pilot.mjs
node scripts/test-region-terrain.mjs
node scripts/test-auralis-slice.mjs
```

[Prüfstand dieser Grafikversion](docs/qa/PHYSICAL_ASSETS_2026-10-23.md) · [Asset-Pipeline](docs/ASSET_PIPELINE.md) · [Grafikprofile](docs/AURALIS_GRAPHICS.md) · [GLB-Vertrag](docs/AVATAR_GLB_CONTRACT.md) · [Blockout-Archiv](client/blockout.html) · [Projektpräsentation](client/presentation/index.html)

Der aktuelle Stand ist ein lokaler Einzelspieler-Prototyp. Kampf, Multiplayer, Backend, zusammenhängende Regionen und die Freigabe auf echten Endgeräten stehen aus.

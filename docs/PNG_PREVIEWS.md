# 🖼️ NexoMMORPG · PNG Assets (22. Oktober 2026)

## Auf GitHub committed

| Datei | Inhalt | Format / Status |
|---|---|---|
| [Full-Skin-Atlas](../assets/characters/previews/png/nexo-full-100-atlas.png) | 100 Charakter-Symbolvorschauen | PNG 720×820, 10×10 |
| [Mini-Skin-Atlas](../assets/characters/previews/png/nexo-mini-100-atlas.png) | 100 Mini-/Chibi-Symbolvorschauen | PNG 720×820, 10×10 |
| [Humanoid-Preview](../assets/characters/base/previews/nexo-humanoid-blockout-illustration.png) | vereinfachte Stilillustration des Humanoid-Blockouts | PNG 96×160 |
| [Mini-Preview](../assets/characters/base/previews/nexo-mini-blockout-illustration.png) | vereinfachte Stilillustration des Mini-Blockouts | PNG 96×160 |

Diese PNGs wurden aus den Farbpaletten und Konzeptinformationen der 100er-Katalogdatei programmatisch gezeichnet. **Sie sind weder exakte Rasterisierungen der 200 detaillierten SVG-Konzeptblätter noch in einer 3D-Engine gerenderte Ansichten von Mesh/GLB-Dateien.** Das wird bewusst nicht behauptet.

### Zuordnung: Atlas-Cropping

- Spalten 10, Zeilen 10, Kachel 72×82 px.
- Für Skin Nummer `sequence` (1–100): `x=((sequence-1)%10)*72`, `y=Math.floor((sequence-1)/10)*82`.
- Derselbe Zellenindex gilt für Full- und Mini-Atlas.
- Der JSON-[Atlasindex](../assets/characters/previews/png/manifest.json) verknüpft Skin-IDs, Mini-IDs, PNG-Pfade und Koordinaten.
- Automatischer Containercheck: `node scripts/check-png-previews.mjs`.

### Wirkliche 3D-Dateien

Die beiden bereits auf `main` vorhandenen GLB-Blockouts liegen unter [`assets/characters/base/`](../assets/characters/base/). Sie enthalten einfache prozedurale Boxfiguren mit einer 7-Joint-Hierarchie und Clips namens Idle/Walk/Run; **sie sind keine fertig ausmodellierten 3D-Skins**. Diese vier PNG-Vorschauen sind nicht als GLB-Rendernachweis geeignet.

### Quellbilder außerhalb von GitHub

Vier früher bereitgestellte **PNG-Originalillustrationen** (Phönix-Einzelbild, Wasserdrache-Konzeptbogen, Phönix-Turnaround und NexoMMORPG-Roadmap-Poster) sind nicht durch diese GitHub-Änderung hochgeladen. Die Quelldateien können separat in einer ZIP-Übergabe bereitgestellt werden. Um die Originalqualität zu bewahren, sollten sie unverändert über einen autorisierten binären Git-Upload in `assets/characters/reference/` übernommen werden. Eine automatisch verkleinerte, nachgezeichnete oder umkodierte PNG-Vorschau ist kein Ersatz.

## Nächste Qualitätsgates

1. Original-PNGs als unveränderte Binärdateien auf GitHub committen und SHA-256 prüfen.
2. Zwei GLB-Dateien mit Khronos glTF Validator und tatsächlichem GLTFLoader/AnimationMixer laden.
3. Erst danach echte 3D-Viewport-Screenshots (nicht Illustration) als PNG hinzufügen.
4. Fertige 100 Full + 100 Mini 3D-Outfits erst nach Modelling/Rigging/QA als `game-ready` markieren.


## Softwaregerenderte Vorschauen der tatsächlich vorhandenen GLBs

Ergänzend zu den illustrativen 2D-Atlanten sind **12 eigenständige PNG-Ansichten direkt aus der jeweils committed GLB-Mesh-Geometrie** erzeugt worden (320×320 px). Hier werden POSITION, Dreiecksindizes und Basis-Materialfarben aus glTF verwendet und per Software-Orthoprojektion schattiert. **Dies ist keine Grafik-Engine-Ausgabe** und prüft weder Animationen noch PBR-Texturen, Rig-Deformationen oder FPS.

- [`neralyth.png`](../assets/models/previews/png/neralyth.png) – [Quellmodell](../assets/models/neralyth.glb)
- [`astraeon.png`](../assets/models/previews/png/astraeon.png) – [Quellmodell](../assets/models/astraeon.glb)
- [`cryovar.png`](../assets/models/previews/png/cryovar.png) – [Quellmodell](../assets/models/cryovar.glb)
- [`nexo-explorer-01.png`](../assets/models/previews/png/nexo-explorer-01.png) – [Quellmodell](../assets/models/nexo-explorer-01.glb)
- [`nocthyr.png`](../assets/models/previews/png/nocthyr.png) – [Quellmodell](../assets/models/nocthyr.glb)
- [`nyxflame.png`](../assets/models/previews/png/nyxflame.png) – [Quellmodell](../assets/models/nyxflame.glb)
- [`pyrax.png`](../assets/models/previews/png/pyrax.png) – [Quellmodell](../assets/models/pyrax.glb)
- [`sylvara.png`](../assets/models/previews/png/sylvara.png) – [Quellmodell](../assets/models/sylvara.glb)
- [`terragon.png`](../assets/models/previews/png/terragon.png) – [Quellmodell](../assets/models/terragon.glb)
- [`voltaryn.png`](../assets/models/previews/png/voltaryn.png) – [Quellmodell](../assets/models/voltaryn.glb)
- [`nexo-humanoid-v1-blockout.png`](../assets/models/previews/png/nexo-humanoid-v1-blockout.png) – [Quellmodell](../assets/characters/base/nexo-humanoid-v1-blockout.glb)
- [`nexo-mini-v1-blockout.png`](../assets/models/previews/png/nexo-mini-v1-blockout.png) – [Quellmodell](../assets/characters/base/nexo-mini-v1-blockout.glb)

Maschinenlesbarer [3D-PNG-Index](../assets/models/previews/png/manifest.json). Die ursprünglich hochaufgelösten Phoenix-/Wasserdrachen-Quellzeichnungen aus dem Chat sind dadurch **nicht automatisch auf GitHub gespeichert**; deren Originalbytes müssen weiterhin separat übertragen werden.

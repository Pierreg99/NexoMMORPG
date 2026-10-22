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

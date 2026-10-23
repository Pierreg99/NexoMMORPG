# Fotografische PBR-Quellen

Sieben Textursets von [Poly Haven](https://polyhaven.com/textures), **CC0 1.0**: Metall (`metal_plate`), Gewebe (`denim_fabric`), Leder (`brown_leather`), Schnee (`snow_02`), Sand (`coast_sand_01`), Basalt (`dark_rock_02`) und Erde (`brown_mud_02`).

Die 21 unveränderten JPEG-Originale enthalten jeweils Farbe, OpenGL-Normalen und Rauheit in 1K. [manifest.json](manifest.json) dokumentiert die einzelnen Quell-URLs und SHA256-Prüfsummen. Der Download prüft zusätzlich die MD5-Angaben des Anbieters:

```bash
node scripts/fetch-pbr-assets.mjs
```

Das Spiel lädt ausschließlich lokale Dateien. Blender bettet für die Modelle 512-Pixel-Versionen in die GLBs ein; der Cache unter `build/physical-textures/` kann jederzeit neu erzeugt werden. Die Materialfarben bleiben als glTF-Faktoren erhalten. Geometrie und Animationen entstehen aus den eigenen Blender-Skripten unter `tools/blender/`.

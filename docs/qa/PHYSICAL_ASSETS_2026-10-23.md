# Modelle und Landschaften — 23.10.2026

Die Änderung ersetzt die frühere Figurenkomposition durch detailliertere prozedurale Rüstung, Hände, Stiefel, Verschlüsse und gefaltete Mäntel. Sie ergänzt modellierte Drachen- und Itemdetails, fotografische PBR-Materialien sowie sieben weitere begehbare Biome neben Auralis. Die README zeigt tatsächliche GLB-Studiobilder und WebGL-Aufnahmen.

## Nachweise

| Prüfung | Ergebnis | Evidenz |
|---|---|---|
| 40 Hauptkatalog-GLBs, Khronos und Rig-/Socket-/Clip-Budgets | E0/W0 für alle 40 | [Modellreport](../../assets/models/models-report.json) |
| Beide Scout-Piloten, offizieller Khronos-Validator | E0/W0 für beide | [Validator](physical-assets-2026-10-23/scout-validator.json) |
| Beide Piloten, Byte-Level-Geometrie, UVs, Normalen, Gewichte und Transformkanäle | Bestanden; je 29.220 Dreiecke, 16 Gelenke, drei Clips | [Binärprüfung](physical-assets-2026-10-23/scout-binary.json) |
| 42 GLBs in Blender 4.3.2 importieren und mit Cycles rendern | Bestanden | [Renderliste](physical-assets-2026-10-23/blender-import-render.txt) |
| Acht WebGL-Szenen mit voller Renderpipeline | Bestanden; keine JS-/Shaderfehler oder externen Requests | [Browserreport](physical-assets-2026-10-23/landscape-browser.json) |
| Bewegung im Küstenbiom, Geländehöhe und geschützter Auralis-Spielstand | Bestanden, echte Tastatureingabe | `movement` im Browserreport |
| 42 Modelle im WebGL-Studio, Profile, Fotomodus, Licht und Ressourcenfreigabe | Bestanden; keine Fehler oder externen Requests | [Grafikprüfung](physical-assets-2026-10-23/graphics-browser.json) |
| Questannahme, alle Funde, einmalige Belohnung, Reload, Reset, Touch und deaktivierter Speicher | Bestanden | [Gameplayprüfung](physical-assets-2026-10-23/auralis-browser.json) |
| Gelände, Kollisionsgrenzen, Küste und 21 SHA256-Texturprüfungen | Drei Tests bestanden | `node scripts/test-region-terrain.mjs` |
| Lokale Quest-, Bewegungs- und Speicherregeln | Zwölf Tests bestanden | `node scripts/test-auralis-slice.mjs` |

Die Browseraufnahmen wurden bei 960 × 600 mit **Chromium/SwiftShader**, `quality=balanced&effects=full` erzeugt. Jede Szene rendert nach dem Laden einen tatsächlichen Frame, der für die Aufnahme eingefroren wird. Alle acht Reports bestätigen `simplifiedRenderer=false`, HDR/Bloom und geladene Modelle ohne Fallback. Die Küstenprüfung setzt die Animation fort, bewegt die Figur per Tastatur und prüft danach die Geländehöhe und den unveränderten serialisierten Auralis-Spielstand.

[Browserbilder der acht Regionen](../../assets/previews/world/README.md) · [GLB-Vorschauen](../../assets/models/previews/)

Die Eingabetests warten auf tatsächliche Positionsänderungen. Feste 350-ms-Tastendrücke konnten unter Software-WebGL zwischen zwei Frames liegen und den Speichertest fälschlich ohne Bewegung ausführen. Die vollständige Regression wurde mit der robusteren Wartebedingung erneut bestanden.

[SHA256 der 113 ausgelieferten GLBs, Vorschauen und fotografischen Originale](physical-assets-2026-10-23/artifact-sha256.json).

## Reproduzieren

```bash
(cd tools/validate && npm ci)
node scripts/check-nexus-pilot.mjs
node tools/validate/validate-pilot.mjs
node tools/validate/validate-models.mjs --catalog assets/models/catalog.json --report assets/models/models-report.json
node scripts/test-region-terrain.mjs
node scripts/test-auralis-slice.mjs
node scripts/test-graphics.mjs
CHROME_PATH=/usr/bin/chromium node tools/validate/physical-browser-smoke.mjs --full --movement --screenshots
CHROME_PATH=/usr/bin/chromium node tools/validate/graphics-browser-smoke.mjs
CHROME_PATH=/usr/bin/chromium node tools/validate/auralis-browser-smoke.mjs --screenshots
```

In einem entsprechend isolierten Container kann `NEXO_CHROME_NO_SANDBOX=1` für Chromium nötig sein. Die Skripte geben bei Fehlern einen fehlgeschlagenen Prozessstatus und schreiben ihre Reports unter `build/`.

## Grenzen

Dies ist kein Nachweis für Bildrate, Speicherbedarf oder Temperatur auf physischen PC-/Handy-GPUs. Es gibt noch keine LOD-Kette für die detaillierten Figuren; Qualitätsprofile reduzieren Auflösung, Vegetation, Schatten und Effekte. Software-WebGL erhält vereinfachte Materialien. Studioimporte und Cycles-Bilder ersetzen keinen Blender-Export-Roundtrip und keine finale Art-Abnahme.

Die sieben zusätzlichen Biome sind einzeln auswählbare Landschaften mit einer begrenzten Laufzone, keine nahtlose MMO-Welt. Ihre Quests, gestalteten Landmarken und Übergänge fehlen. Die 100 Full-/Mini-Skinpaare bleiben 2D-Konzepte. Fotorealistische Anatomie, Gesichtsmimik, Kampf, Multiplayer und Backend sind weiterhin offen.

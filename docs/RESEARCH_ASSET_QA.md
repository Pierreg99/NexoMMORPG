# NexoMMORPG – Deep-Research-Asset-Audit (22. Oktober 2026)

## Korrigierter Ist-Bestand

Der zuletzt bestätigte GitHub-`main`-Commit `5cefeb1d047dc4dfe4069e5c1f959727a5bf1bc8` enthält **589 Dateien**, darunter **44 GLB, 139 PNG, 319 SVG und 21 JSON**. [Hauptkatalog](../assets/models/catalog.json): **40** Modellreferenzen. [Nexus-Scout-Pilotkatalog](../data/character-pilot-models.json): **2** eigenständig modellierte glTFv2-Pilotdateien. Zwei weitere Dateien sind generische Blockout-Rigs. [Haupt-Skin-Konzepte](../data/character-skins-v1.json): **100 Full + 100 Mini als SVG**, keine 100 fertigen 3D-Paare.

Frühere Research-Zahlen (393 Dateien/32 GLB/46 PNG) sind überholt. Frühere Behauptungen über tatsächlich bestandene Khronos-Prüfungen bei ca. 90 % der Modelle, einzelne gemeldete glTF-Fehler und erfolgreiche Browser-GLTFLoader-Tests **sind durch keinen unabhängigen Prüfbericht belegt**. Sie dürfen deshalb nicht als technische Diagnose verwendet werden.

## Prüfmatrix

| Gate | Befehl | Beleg | Aktueller Nachweis |
|---|---|---|---|
| 100+100 Design-IDs, 12er-Batch, Modellpfade, PNG-Header, README-Links | `node scripts/audit-asset-integrity.mjs` | JSON-stdout + Exit 0 | Neu vorbereitet, Lauf noch zu bestätigen |
| Struktur der zwei Pilot-GLBs | `node scripts/check-nexus-pilot.mjs` | 16 Gelenke, 3 Clips, GLB2-Container | Bestands-Script vorhanden, kein aktueller Runner-Beleg |
| GLB-Semantik | `(cd tools/validate && npm ci)`, dann `node tools/validate/validate-pilot.mjs` | `build/nexus-scout-validator-report.json`; E0 pro Pilot | **Noch nicht ausgeführt/kein E0-Nachweis** |
| Browser-Load Full & Mini | `python3 -m http.server 8000`, `client/play-glb.html` | sichtbare Figuren, Idle/Walk/Run, GLTFLoader ohne Error | **Offen** |
| Blender-Import | `bpy` oder UI, beide GLBs separat | Rig-Hierarchie, Gewichte, Bindpose, keine Deformationsbrüche | **Offen** |
| Android/Desktop-FPS | definierte Auralis-Szene (je 2 min, Warmup) | Screenshots, FPS-Fenster, Frametimes, Speicher | **Offen** |
| IP / Art | Konzeptquellen, Texturen, Blender-Originale, Reviewer | unterschriebene/markierte QA- und Rechte-Freigabe | **Offen** |

Der neue Check ist bewusst nur **Metadaten + Dateipfad + PNG-Signatur/IHDR**, nicht ein Bilddecoder oder animierter Three.js-Test. Der neue [Khronos-Prüfer](../tools/validate/validate-pilot.mjs) benutzt die bereits im Projekt gepinnte Abhängigkeit `gltf-validator`. Warnungen werden nicht versteckt, Fehler verursachen einen nonzero Exit. Das Resultat eines späteren CI-Laufs entscheidet, ob die Pilotdateien tatsächlich glTF-konform sind.

## Aktuelle Priorität

**P0:** [Runner #9](https://github.com/Pierreg99/NexoMMORPG/issues/9) – Fehler vor Job-Steps klar von echten GLB-/Node-Fehlern trennen. **P1:** Khronos-Bericht / Browser-GPU / Blender. **P2:** echte Full-/Mini-Kunst, Rigging und LOD für zwölf individuelle Konzeptpaare. **P3:** Auralis Quest/Loot/Save, danach Multiplayer.

Offizielle Primärquellen: [Khronos glTF Validator](https://github.com/KhronosGroup/glTF-Validator), [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html), [GitHub Actions Workflow-Logs](https://docs.github.com/en/actions/how-tos/monitor-workflows/use-workflow-run-logs).

## Produktionsrealismus

Ein neues Full-/Mini-Paar gilt erst als `production-approved`, wenn ein eigenständiges 3D-Full- und Mini-Modell samt Clip- und Skinning-Gates existiert, glTF-Validator E0, Desktop- und Android-Messung, Silhouette/UV/LOD und Rechteprüfung dokumentiert sind. **Derzeit: 0/100 freigegebene Paare.** Für 100 Paare sollten Zeiten und Kosten erst anhand real gemessener Piloten skaliert werden, nicht aus reinen SVG-Stückzahlen. Weitere Details: [12er-Pipeline](CHARACTER_SKIN_PIPELINE.md).

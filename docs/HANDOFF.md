# NexoMMORPG – Übergabe

Stand: 22.10.2026

## Implementiert

- Offline-WebGL-2-Blockout mit Bewegung, Orbit-Kamera und vier kosmetischen Farbskins.
- Fokusverlust beendet jetzt auch das Kamera-Ziehen.
- Mobile Richtungstasten liegen oberhalb der Skin-Auswahl, um Überlagerungen auf schmalen Displays zu reduzieren; visuelle Geräteprüfung steht aus.
- Abhängigkeitsfreie Node-Runtime-Smoke-Tests für WebGL-Fallback, Frames, Resize und exklusive Skin-Auswahl. Tastatureingabe und Fokusverlust werden ausgeführt, Bewegung ist noch nicht separat vermessen.
- CI führt Syntax-, Daten-, Runtime- und SVG-Prüfungen aus; manuelles Auslösen und fünf Minuten Timeout ergänzt.
- **Client modularisiert:** Spiel-Logik aus `client/index.html` in `client/main.js` extrahiert. Bereit für weitere Aufteilung und GLTFLoader/Three.js.

## Lokal validiert

```bash
node scripts/check-client.mjs
node --test scripts/test-client.mjs
python3 -c "import xml.etree.ElementTree as ET; ET.parse('assets/characters/skin-concepts.svg')"
node scripts/check-concept-art.mjs
node scripts/build-concept-index.mjs --check
```

Alle Befehle bestanden; zwei Runtime-Tests. Testdoubles simulieren DOM/WebGL. Keine Aussage über Shader-Kompilierung, echte GPU-Ausgabe, FPS oder Android-Kompatibilität.

## Offene Schranken

1. CI-Runner-Problem in Issue #9: letzter untersuchter main-Lauf 39695015597 fehlgeschlagen. Check enthält zwei Annotationen; Annotationen-Endpunkt wird vom Connector abgelehnt. Ursache nicht bestätigt und durch diese Änderungen nicht behoben.
2. Desktop- und Android-Browsertests inklusive schmaler Hoch-/Querformate und echter WebGL-2-Fehlersituation durchführen.
3. GLTFLoader und erstes animiertes GLB integrieren. Keine GLB-Datei oder Multiplayer-Implementation vorhanden.

## Nächster Meilenstein

P0 abschließen: nachvollziehbar grüne CI plus dokumentierter Browser-Test. Danach P1: erster importierter animierter Avatar/Drache und eine wiederholbare Begegnung in Auralis.


## Aktuelle Übergabe 100 Full + 100 Mini (22.10.2026)

Siehe [HANDOVER.md](../HANDOVER.md), [HANDOFF.md](../HANDOFF.md) und [Skin Factory](SKIN_FACTORY.md) für den neuen SVG-/GLB-Blockout-Bestand. Aussagen über fehlende GLBs oben beziehen sich auf den vorherigen Entwicklungsstand. Zwei **generische** Test-GLBs sind jetzt im Git-Baum, keine fertig animierten individuellen Skins.

## Aktuelle Übergabe Modeling-Reference-Konzeptkarten (22.10.2026)

| Artefakt | Bestand | Qualität |
|---|---:|---|
| Konzeptblätter (Modeling Reference) | **74 SVG + 74 PNG** | 2D-Designreferenz (Silhouette, Palette, Clip-Liste), keine 3D-Modelle |
| Kontaktbögen | **9 SVG + 9 PNG** | Gruppenübersicht 1600 × 740 |
| Briefs (Datenvertrag) | **9 JSON** | `data/concept-art/brief-<groupId>.json`, Quelle der Wahrheit |
| Individuelle game-ready 3D-Skin-GLBs | **0** | unverändert; die 10 GLBs in `assets/models/` sind prozedurale Platzhalter |

Index mit allen Blättern: [`assets/models/concepts/README.md`](../assets/models/concepts/README.md) ·
Stilvertrag: [CONCEPT_ART_STYLE.md](CONCEPT_ART_STYLE.md) · Briefs: [`data/concept-art/`](../data/concept-art/) ·
Prüfung: `node scripts/check-concept-art.mjs` · Index erzeugen: `node scripts/build-concept-index.mjs`
(oder `--check`, um nur den Ist-Stand zu vergleichen).

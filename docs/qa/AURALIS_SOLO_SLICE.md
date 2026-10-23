# Auralis — Prüfprotokoll vom 23.10.2026

## Automatisierte Regeln

```bash
node --test scripts/test-auralis-slice.mjs scripts/test-glb-playground.mjs
```

**Bestanden: 16/16.** Zwölf Verhaltenstests prüfen Reichweite, Pickup-Voraussetzungen, doppelte Interaktionen, abgeleitete Inventarmengen, einmalige Belohnung, vollständigen Questpfad, Save-Versionen und Zustandskonsistenz, Kollisionsgleiten, Weltgrenzen und Bewegungsnormalisierung. Vier vorhandene Prüfungen kontrollieren die GLB-Katalog-/Pilot-Anbindung. Die neuen Regeln laufen auch im statischen CI-Workflow.

Die Tests deckten entfernte Interaktionen, Belohnungen durch inkonsistente Inventarzähler und widersprüchliche Saves auf. Die Spielregeln prüfen nun die kanonischen Weltpositionen und tatsächlich eingesammelte IDs.

## Browser-Regression

```bash
(cd tools/validate && npm ci)
CHROME_PATH=/path/to/chrome node tools/validate/auralis-browser-smoke.mjs
```

In einem isolierten Root-Container kann zusätzlich `NEXO_CHROME_NO_SANDBOX=1` erforderlich sein. `--screenshots` aktiviert optionale Aufnahmen; der Bericht liegt in `build/auralis-browser-report.json`.

Der Lauf lädt die echten Nexus-Scout-/Neralyth-GLBs und alle sieben lokalen Texturen. Er prüft Grafikprofile, Tastaturbewegung, Questannahme, drei Pickups, partielle und vollständige Saves nach Reload, wiederholte Belohnungsabholung, Reset, Touch-Steuerung und Panel-Abstände bei 390×844, 320×568 und 844×390. Beschädigtes JSON und gesperrter Browser-Speicher werden getrennt geprüft.

**Ergebnis:** Der Desktop-/Questabschnitt des vollständigen Laufs bestand: alle Texturen und Profile, komplette Quest, Save/Reload, einmalige Belohnung und Reset. Die Prüfung beim Verkleinern des mobilen Viewports fand einen Canvas-Überlauf. Der Canvas verwendet jetzt CSS-Abmessungen und die tatsächliche Viewportgröße statt einer alten Pixelbreite.

Der anschließende gezielte Lauf mit `--mobile-only` bestand **4/4 Prüfgruppen**: Touch/Panel-Abstände, schmales Portrait und Landscape, beschädigtes JSON sowie gesperrter Speicher. Browser-Konsole und Seitenskripte meldeten dabei keine Fehler. Der Desktopabschnitt und die gezielte Wiederholung decken alle neun Prüfgruppen ab; ein weiterer vollständiger Lauf nach dem Größenfix wurde nicht wiederholt.

## Aussagegrenzen

Umgebung: Chromium 154.0.8037.57, Linux, Headless, ANGLE/SwiftShader. Damit werden Software-WebGL und emulierte Touch-Viewports geprüft. Hardware-PBR, Hardware-Schatten, reale Android-Eingabe, Energieverbrauch und Ziel-FPS sind damit nicht freigegeben. Die stilisierten Charakter- und Drachenmodelle behalten ihren Pilotstatus.

Die FPS-Anzeige verwendet jetzt die echte vergangene Framezeit. Die Begrenzung des Bewegungsschritts verändert die gemeldeten FPS nicht mehr.

## Offene Geräteabnahme

- [ ] Desktop mit Hardware-WebGL: PBR-Materialien und alle Schattenprofile prüfen.
- [ ] Echtes Android-Gerät: Touch, Rotation, Save beim Verlassen der App und Wiederaufnahme prüfen.
- [ ] Quest und Save/Reset über einen wiederholbaren zehnminütigen Spielpfad abnehmen.
- [ ] FPS, Speicher und thermisches Verhalten auf Zielgeräten protokollieren.
- [ ] GitHub Actions tatsächlich grün nachweisen; bekannte Runner-Triage separat verfolgen.

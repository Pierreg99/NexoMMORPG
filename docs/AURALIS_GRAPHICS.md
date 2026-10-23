# NEXO — realistischere Grafik

Stand: 23. Oktober 2026. Einstieg: `python3 -m http.server 8000`, dann [Auralis](../client/index.html). `/client/` startet direkt die neue Darstellung; der frühere Offline-Blockout liegt unter `client/blockout.html`. Spielclient und [Materialstudio](../client/models-viewer.html?model=neralyth) laden ihre Three.js-Module und Assets vollständig lokal. Für den Spielstart ist kein npm und kein CDN erforderlich.

## Renderer und Oberflächen

Die gemeinsame Pipeline verarbeitet lineare HDR-Farben, SSAO im Cinematic-Profil, zurückhaltendes Highlight-Bloom, Farbkorrektur, ACES-Tonemapping, sRGB-Ausgabe und FXAA. Schattenkarten und Reflexionen aus dem atmosphärischen Himmel ergänzen die Beleuchtung. Das Performance-Profil rendert direkt und gibt die Post-Processing-Ziele frei.

Die neu erzeugten GLBs besitzen eigene UVs, Tangenten und eingebettete fotografische PBR-Materialien; Spiel und Viewer übernehmen diese unverändert. Die zusätzliche objektbasierte Mikrostruktur bleibt für ältere Materialien ohne eigene Texturen verfügbar. Software-WebGL verwendet vereinfachte Lambert-Materialien. Rigs, Clips und Sockets bleiben erhalten. [Modell- und Landschaftsumbau mit Prüfstand](qa/PHYSICAL_ASSETS_2026-10-23.md).

Elf lokale fotografische 1K-Texturen liefern Farbe, Normalen und Rauheit für Boden, Rinde, Stein und Nadelvegetation. [CC0-Quellen und Prüfsummen](../assets/textures/auralis/README.md). Grobe Farbvariation reduziert die sichtbare Wiederholung des Waldbodens; Regen verdunkelt feuchte Flächen und senkt ihre Rauheit.

## Auralis

- Dichtere, instanzierte Nadelbäume, bis zu 22.000 windbewegte Grashalme, Farne und kleine Steine.
- Flacher See mit animierten Oberflächennormalen, Himmelsreflexion und felsigem Ufer. Er liegt westlich außerhalb der unveränderten begehbaren Fläche.
- Atmosphärischer Himmel mit prozeduralen Wolken, Landschaftsnebel und vier Stimmungen: Goldene Stunde, Tageslicht, Blaue Stunde und Regen. Himmelsreflexion und Licht werden gemeinsam aktualisiert.
- In höheren Profilen animierter Regen beziehungsweise dezente schwebende Partikel. Dies sind Darstellungszustände, keine zusätzlichen spielbaren Regionen.

## Weitere Landschaften

Über die Regionsauswahl sind zusätzlich Frostspire, Emberforge, Tideglass, Verdant, Umbral, Sunscar und Celestial begehbar. Sie kombinieren deterministische Höhenfelder mit fotografischen Schnee-, Sand-, Gesteins- und Erdböden, passender Vegetation sowie Wasser oder Lava. Kollision und Spielfigur nutzen dieselbe Höhenfunktion; der Auralis-Spielstand bleibt beim Erkunden erhalten. Die sieben zusätzlichen Szenen enthalten noch keine eigenen Quests oder ausgearbeiteten Orte. [21 zusätzliche CC0-Originale](../assets/textures/physical/README.md).

## Grafikprofile für PC und Handy

| Profil | Pixelverhältnis max. | Schattenkarte | Gras | Bäume max. | Effekte |
| --- | ---: | ---: | ---: | ---: | --- |
| Cinematic | 1,75 | 2048 | 22.000 | 190 | HDR, SSAO, Bloom, Farbkorrektur, FXAA |
| Ausgewogen | 1,25 | 1024 | 9.000 | 110 | HDR, Bloom, Farbkorrektur, FXAA |
| Performance · Mobil | 1,0 | aus | 1.800 | 55 | direkte Darstellung, reduzierte Oberflächendetails |

Touch-Geräte starten mit Ausgewogen, andere Geräte mit Cinematic. Das Gerät begrenzt zusätzlich das Pixelverhältnis. Qualität, Licht und Umgebungsbewegung werden unabhängig vom Quest-Spielstand unter `nexo-graphics-v1` gespeichert. Gesperrter oder beschädigter lokaler Speicher verhindert den Start nicht. URL-Parameter überschreiben das gespeicherte Profil: `play-glb.html?quality=performance&atmosphere=daylight`.

Software-Renderer verwenden eine vereinfachte Umgebung, Kontaktflächen und weniger Vegetation, ohne HDR-Effekte oder Schattenkarten. Fehlendes `EXT_color_buffer_float` deaktiviert die HDR-Pipeline ebenfalls. `?qa=1&effects=full` erzwingt die vollständigen Effekte für Shader-Diagnosen; es ist kein Leistungsprofil für Spieler.

## Licht, Fotomodus und Bewegung

Unter **Licht & Fotomodus** lassen sich die Stimmung und **Weniger Umgebungsbewegung** einstellen. Der Systemwunsch `prefers-reduced-motion` wird beim ersten Start berücksichtigt. Reduzierte Bewegung stoppt Regen, Wind, Wasseranimation, Portalpuls und Splitterschweben. Figurenanimation und Kamera bleiben bedienbar.

**H** blendet das HUD für eigene Screenshots aus. **H**, **Esc** oder der sichtbare Rückkehrbutton stellen es wieder her. Die Orbit-Kamera bleibt verfügbar; die Grafikoptionen sind auch per Tastatur bedienbar.

Das Materialstudio zeigt alle 40 Katalogmodelle und beide Full-/Mini-Piloten mit derselben Oberflächenbehandlung, Studio-Reflexionen, Boden, optionalem Raster und drei Qualitätsstufen. Modellwechsel geben Geometrien, Materialien, Texturen und Skelette frei; verspätete Ladevorgänge überschreiben keine neuere Auswahl.

## Reproduzierbare Prüfung

```bash
npm ci --prefix tools/validate
node --test scripts/test-graphics.mjs
CHROME_PATH=/path/to/chrome node tools/validate/auralis-browser-smoke.mjs --screenshots
CHROME_PATH=/path/to/chrome node tools/validate/graphics-browser-smoke.mjs --full-effects --screenshots
```

Der erste Browserlauf prüft Bewegung, Quest, Loot, Save/Reload und Touch-Layouts. Der Grafiklauf blockiert alle externen Requests und prüft lokale Texturen/Module, Materialwechsel, Einstellungen, Fotomodus und sämtliche 42 Modelle im Materialstudio. `--full-effects` führt zusätzlich HDR, SSAO, Bloom, Schatten, Wasser und Regen aus und prüft den Wechsel zur direkten Darstellung. JSON-Berichte und optionale Screenshots entstehen in `build/`.

Der vendorte Three.js-Bestand trägt die originale MIT-Lizenz und ein SHA-256-Manifest. Regeneration: `npm ci --prefix tools/validate && node scripts/vendor-three.mjs`. Fremdcode wird nicht manuell verändert.

## Grenzen

Figuren und Drachen bleiben geometrisch einfache Pilotmodelle. Renderer- und Materialverbesserungen ersetzen keine anatomisch detaillierten Modelle, UV-/PBR-Produktion, Haare, Gesichtsanimation oder LOD-Produktion. Die sieben anderen Regionen bleiben Konzepte. Das Ergebnis ist eine realistischere Darstellung des vorhandenen Spiels, kein vollständig fotorealistisches MMORPG. Headless- und Software-WebGL-Läufe belegen Shader-Funktion, keine Desktop-GPU- oder Android-Leistung.

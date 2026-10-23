# Auralis — Grafik und Bedienung

Stand: 23. Oktober 2026. Der visuelle Ausbau ist in `client/play-glb.html` integriert.

## Umgebung und Materialien

- Fotografische 1K-Farb-, Normal- und Rauheitstexturen für den Waldboden.
- Eigene Farbtexturen für Rinde und Stein sowie fotografische Nadel- und Alphakarten für die Vegetation.
- ACES-Tonemapping, sRGB-Farbausgabe, atmosphärischer Himmel und daraus berechnete Umgebungsreflexionen.
- Warmes Sonnenlicht, Kontaktschatten, Distanznebel und eine unregelmäßige Steinspur.
- Instanzierte Bäume und windbewegtes Gras; die Bäume innerhalb der Spielzone verwenden die Positionen der Kollisionslogik.
- Ein Steinportal mit animiertem Energiefeld und lokalen Lichtreflexen.

Alle sieben fotografischen Texturen liegen im Repository. Die [Quellen und SHA-256-Prüfsummen](../assets/textures/auralis/README.md) dokumentieren ihre CC0-Herkunft. Three.js benötigt weiterhin das vorhandene CDN.

Die Figuren und der Drache bleiben die bestehenden stilisierten Pilotmodelle. Der realistischere Renderer ersetzt keine detailreiche Charaktermodellierung, Retopologie, Haut-/Schuppenmaterialien oder Geräteabnahme.

## Grafikprofile

| Profil | Pixelverhältnis maximal | Schattenkarte | Grashalme |
| --- | ---: | ---: | ---: |
| Cinematic | 1,75 | 2048 | 14.000 |
| Ausgewogen | 1,25 | 1024 | 6.500 |
| Performance | 1,0 | deaktiviert | 1.800 |

Touch-Geräte starten mit **Ausgewogen**, andere Geräte mit **Cinematic**. URL-Beispiel: `play-glb.html?quality=performance`.

Erkannte Software-Renderer verwenden höchstens Pixelverhältnis 1, einen einfachen Nebelhintergrund, diffuse Umgebungsmaterialien, weniger Vegetation und weiche Kontaktflächen statt Schattenkarten. Normal-/Rauheitsauswertung und vollständige PBR-Beleuchtung werden auf Hardware geprüft. Auf Hardware nutzt Ausgewogen vereinfachte Baumkronen für die Schatten; Cinematic verwendet die Nadelgeometrie. Die Software-Diagnose ist keine GPU-Leistungsmessung oder Hardware-Schattenabnahme.

## HUD und Buttons

Obsidianfarbene Panels, warme Metallkanten, klare Beschriftungen und abgestufte Druck-/Hover-Zustände ersetzen die blauen Demo-Panels. Tastaturfokus ist sichtbar, die Bewegungsbuttons verwenden SVG-Pfeile und die Questanzeige besitzt drei Fortschrittsmarken. Touch-Steuerung und Questpanel stehen in einem gemeinsamen Layout, damit sie sich beim Drehen des Geräts nicht verdecken.

## Reproduzierbare Prüfung

```bash
(cd tools/validate && npm ci)
CHROME_PATH=/path/to/chrome node tools/validate/auralis-browser-smoke.mjs
```

Der Browserlauf lädt die echten GLBs und lokalen Texturen, schaltet alle Profile, durchläuft Quest und Save/Reload und prüft die Bedienung in drei mobilen Viewports. Der Bericht entsteht unter `build/`; `--screenshots` ergänzt Bildaufnahmen. Das [QA-Protokoll](qa/AURALIS_SOLO_SLICE.md) trennt diese Diagnose von den offenen Desktop-/Android-Hardware-Gates.

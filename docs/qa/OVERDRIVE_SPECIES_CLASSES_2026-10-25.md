# Precision Overdrive · Spezies und Klassenstile · 25.10.2026

Der Pass ergänzt **alle 26 vorhandenen Figuren-/Kreaturen-/Reittier-/Tiermodelle**, einschließlich Phoenix, Fauna, beiden Dämonen und den vier Blocky-Varianten. Es handelt sich um Modellquellen einschließlich Varianten, nicht um 26 unterschiedliche biologische Arten oder neue spielbare Charaktere. Die vier Avatare bleiben dieselben vier Modelle.

Die neuen Teile folgen vorhandenen Knochen: segmentierte Arm-/Beinfassungen bei Humanoiden, artikulierte Beschläge an Drachen und Reittieren, leichte Feder-/Fußspangen am Phoenix, kleine angepasste Rücken-/Flügel-/Panzerdetails an Fauna sowie Schließen und Platten an Wächtern und Dämonen. Biologische Oberflächen und vorhandene Materialien bleiben erhalten. Die Erweiterung ersetzt diese Flächen nicht durch einheitliches Metall.

Über die 26 Quellen kommen insgesamt **8.692 Dreiecke** und **1.251.248 GLB-Bytes** hinzu. Die drei detaillierten Avatare liegen jetzt bei jeweils **21.636 Dreiecken**, zuzüglich des gewählten nativen Klassenmoduls. Das ist ein Detailpass auf Entwicklungsassets und keine fotorealistische Gesamtabnahme.

## Zehn auswählbare Klassenstile

Im Godot-Menü steht zusätzlich **Klassenstil · kosmetisch**. Die Auswahl wird gespeichert und in einer frischen Szene samt Menüposition wiederhergestellt. Die Module verwenden die vorhandenen Chest-/chest-Knochen, sind auf die Avatargröße angepasst und folgen dessen Animation. Die zehn Rollen entsprechen den vorhandenen Rollen der 100 Skin-Konzepte; die Stile sind keine zusätzlichen Kampfklassen mit eigenen Werten/Fähigkeiten und keine 200 individuell modellierten Outfits.

| Stil | Sichtbare Ausrüstung | Tatsächliche Godot-Aufnahme |
|---|---|---|
| Guardian · Wächter | Gestaffelte Schulterplatten | [Bild](overdrive-all-2026-10-25/class-Guardian.png) |
| Mage · Magier | Rückenfokus mit Ring und Kern | [Bild](overdrive-all-2026-10-25/class-Mage.png) |
| Support · Unterstützer | Relaisgehäuse und Antennen | [Bild](overdrive-all-2026-10-25/class-Support.png) |
| Artisan · Handwerker | Werkzeugtaschen und Hammerhalter | [Bild](overdrive-all-2026-10-25/class-Artisan.png) |
| Duelist · Duellant | Gekreuzte Klingenfassungen | [Bild](overdrive-all-2026-10-25/class-Duelist.png) |
| Healer · Heiler | Vorratstasche mit drei Vialfassungen | [Bild](overdrive-all-2026-10-25/class-Healer.png) |
| Tracker · Fährtenleser | Optikmodul und schmale Rückentasche | [Bild](overdrive-all-2026-10-25/class-Tracker.png) |
| Summoner · Beschwörer | Fokusrippen und Siegelring | [Bild](overdrive-all-2026-10-25/class-Summoner.png) |
| Collector · Sammler | Drei einzelne Sammeltaschen | [Bild](overdrive-all-2026-10-25/class-Collector.png) |
| Scout · Kundschafter | Schulterscanner und kleine Tasche | [Bild](overdrive-all-2026-10-25/class-Scout.png) |

![Guardian im tatsächlichen Godot-Renderer](overdrive-all-2026-10-25/class-Guardian.png)

![Mage im tatsächlichen Godot-Renderer](overdrive-all-2026-10-25/class-Mage.png)

Diese Aufnahmen verwenden eine isolierte Prüfbühne mit zusätzlichem Licht im echten Godot/OpenGL-Renderer. Sie zeigen die Full-Scout-Variante; der Test prüft zusätzlich Mini, Explorer und Blocky. Figuren sind für die Stilaufnahmen in einer tatsächlich importierten Bewegungsanimation angehalten. Bei der Blocky-Figur erhalten auch die prozeduralen Klassenmodule kantige, gerasterte Formen.

## Vergleich von Modellquellen

Je Vorher-/Nachher-Paar verwendet Blender dieselben Bildgrenzen, Beleuchtung und Clipzeit. Die Änderungen sind klein und auf Beschläge/Spangen beschränkt; Grundkörper und vorhandene organische Oberflächen bleiben erhalten. Die [Vergleichsmetadaten](overdrive-all-2026-10-25/comparison-renders.json) beschreiben die tatsächlichen Renderläufe.

| Quelle | Vorher | Nachher |
|---|---|---|
| nyxflame | [Aufnahme](overdrive-all-2026-10-25/nyxflame-before.png) | [Aufnahme](overdrive-all-2026-10-25/nyxflame-after.png) |
| enemy-bogwraith | [Aufnahme](overdrive-all-2026-10-25/enemy-bogwraith-before.png) | [Aufnahme](overdrive-all-2026-10-25/enemy-bogwraith-after.png) |
| explorer-blocky | [Aufnahme](overdrive-all-2026-10-25/explorer-blocky-before.png) | [Aufnahme](overdrive-all-2026-10-25/explorer-blocky-after.png) |

## Vollständige Abdeckung

Jede Zeile besitzt eine tatsächlich geänderte GLB und eine aktualisierte Blender-Vorschau. Der native Renderer importiert zusätzlich alle 26 Quellen und prüft das Vorhandensein ihrer `species_overdrive`-Geometrie.

| Modell | Dreiecke vorher → nachher | Aktuelle Vorschau |
|---|---:|---|
| nexo-explorer-01 | 21,240 → 21,636 | [Bild](../../assets/models/previews/nexo-explorer-01.png) |
| neralyth | 24,492 → 24,932 | [Bild](../../assets/models/previews/neralyth.png) |
| pyrax | 24,492 → 24,932 | [Bild](../../assets/models/previews/pyrax.png) |
| cryovar | 24,580 → 25,020 | [Bild](../../assets/models/previews/cryovar.png) |
| sylvara | 25,646 → 26,086 | [Bild](../../assets/models/previews/sylvara.png) |
| nocthyr | 24,580 → 25,020 | [Bild](../../assets/models/previews/nocthyr.png) |
| voltaryn | 24,580 → 25,020 | [Bild](../../assets/models/previews/voltaryn.png) |
| astraeon | 25,838 → 26,278 | [Bild](../../assets/models/previews/astraeon.png) |
| terragon | 24,802 → 25,242 | [Bild](../../assets/models/previews/terragon.png) |
| nyxflame | 6,344 → 6,740 | [Bild](../../assets/models/previews/nyxflame.png) |
| mount-tidestrider | 24,034 → 24,474 | [Bild](../../assets/models/previews/mount-tidestrider.png) |
| mount-emberhound | 24,034 → 24,474 | [Bild](../../assets/models/previews/mount-emberhound.png) |
| fauna-fox | 12,360 → 12,580 | [Bild](../../assets/models/previews/fauna-fox.png) |
| fauna-bird | 3,030 → 3,206 | [Bild](../../assets/models/previews/fauna-bird.png) |
| fauna-frog | 11,632 → 11,896 | [Bild](../../assets/models/previews/fauna-frog.png) |
| fauna-beetle | 6,362 → 6,670 | [Bild](../../assets/models/previews/fauna-beetle.png) |
| enemy-shardling | 5,038 → 5,346 | [Bild](../../assets/models/previews/enemy-shardling.png) |
| enemy-bogwraith | 8,000 → 8,396 | [Bild](../../assets/models/previews/enemy-bogwraith.png) |
| explorer-blocky | 2,124 → 2,184 | [Bild](../../assets/models/previews/explorer-blocky.png) |
| pyrax-blocky | 672 → 792 | [Bild](../../assets/models/previews/pyrax-blocky.png) |
| sylvara-blocky | 720 → 840 | [Bild](../../assets/models/previews/sylvara-blocky.png) |
| mount-tidestrider-blocky | 504 → 624 | [Bild](../../assets/models/previews/mount-tidestrider-blocky.png) |
| enemy-infernal-sentinel | 12,712 → 13,020 | [Bild](../../assets/models/previews/enemy-infernal-sentinel.png) |
| enemy-abyssal-archon | 12,888 → 13,196 | [Bild](../../assets/models/previews/enemy-abyssal-archon.png) |
| nexus-scout-full-pilot | 21,240 → 21,636 | [Bild](../../assets/models/previews/nexus-scout-full-pilot.png) |
| nexus-scout-mini-pilot | 21,240 → 21,636 | [Bild](../../assets/models/previews/nexus-scout-mini-pilot.png) |

## Prüfstand und Grenzen

- [Bytevergleich](overdrive-all-2026-10-25/contracts.json): alle 26 GLBs tatsächlich geändert; alle **139 betroffenen Clips** behalten ihre Zeit-/Bewegungspuffer, die Reihenfolge der Skelettgelenke und vorhandene Knotennamen. Die vier Blocky-GLBs behalten ihr 0,1-Meter-Raster und ihre zwei Materialien.
- Vollständiger glTF-/Modellvertrag: 44 Generator-Modelle bestehen; die [beiden Scout-Piloten](overdrive-all-2026-10-25/pilot-validator.json) bestehen zusätzlich mit null Validatorfehlern und null Warnungen.
- [Echter Renderer](overdrive-all-2026-10-25/visual.json): **39 Bilder** aus 26 Speziesquellen, zehn Klassenstilen und drei Grafikprofilen. **40 Menüsignal-/Stil-/Avatar-Kombinationen** folgen der tatsächlichen Run-Animation; ein frischer Szenenstart stellt Mage und die Menüauswahl wieder her. Software-Rendering mit Mesa/llvmpipe. Beim Beenden bleiben zwei Texturfreigabe-Warnungen von jeweils 349.524 Bytes im Cinematic-Durchlauf offen; das ist keine fehlerfreie GPU-Abnahme.
- [Laufzeit](overdrive-all-2026-10-25/runtime.json): 46 importierte Modelle, insgesamt 145 Clips, zwölf Regionen mit Bodenkontakt, neun Fähigkeiten, 13 Items, Touch und isolierter Speicherlauf bestehen.
- [Kampagne](overdrive-all-2026-10-25/campaign.json): zwölf Abschlüsse, 600 Essenz, einmalige Waffen-/Itembeute und Speicherfortsetzung bestehen. Nähe und Abklingzeiten bleiben geskriptet.
- [Unreal-Quellen](overdrive-all-2026-10-25/fbx.json): die 26 betroffenen Mesh-FBXs und 139 Animations-FBXs wurden lokal neu erzeugt. Native Klassenmodule, Import-/Materialkontrolle, neue Rückimportabnahme und Unreal-Build bleiben offen. Die prozeduralen Klassenkits und ihr Selektor sind derzeit Godot-Funktionen; MJS übernimmt die gemeinsamen geänderten GLBs.

## Neue Pakete

Die [signierte ARM64-Entwicklungs-APK](overdrive-all-2026-10-25/android.json) umfasst **131.255.009 Bytes**; SHA256 `755b4f5f4b9dd3d70602fe226bbf30de635264a46b6b69a327b763294b975bff`. Alle 46 Modellressourcen, vier gemeinsame Kataloge plus Overdrive-Profile, vier Shader, Legierungstexturen, Signatur und 16-KiB-Archivausrichtung sind geprüft. Installation, FPS und Temperatur auf dem Xiaomi Pad 7 sind noch nicht abgenommen. Datei: `build/android-godot/Nexo-arm64-debug.apk`.

[MJS-Pakete](overdrive-all-2026-10-25/mjs.json), aktualisierte Quellen für 25 (`play`) beziehungsweise 46 (`full`) Modelle:

- `Nexo-MJS-play.zip`: 40,970,402 Bytes; SHA256 `43b97a2c2612c10b6d6e2bc2edc0450c026ae901833118427649804b7273694c`.
- `Nexo-MJS-full.zip`: 53,492,404 Bytes; SHA256 `17d5828185dded774b94b680cc6c8527b48eef8b0db902019750e036e1721dae`.

Die Pakete liegen lokal im Arbeitsbereich. GitHub-Release-Dateiupload war zuletzt durch HTTP 401 blockiert; GitHub Actions durch die Konto-Abrechnung. Daher wird kein nicht vorhandener Paketdownload angeboten. Der Android-Bericht enthält weiterhin den bekannten Vorlagenhinweis.

[Quellstand und Belegprüfsummen](overdrive-all-2026-10-25/provenance.json) · [Godot](../../godot/README.md) · [Android](../GODOT_ANDROID.md) · [Roadmap](../UNREAL_ROADMAP.md)

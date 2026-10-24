# Charaktere und Tiere · 24.10.2026

Der Modellpass aktualisiert **alle 24 vorhandenen Figuren-/Tiermodelle**: vier Spieler-Modelle, 13 Kreaturen einschließlich Wächter, drei Reittiermodelle und vier Tierarten. Die GLBs sind die gemeinsamen Modellquellen von Godot, MJS und der vorbereiteten Unreal-Pipeline.

Dieser Bericht hält den damaligen Stand und seine Paketprüfsummen fest. Der folgende [Precision-Overdrive-Pass](PRECISION_OVERDRIVE_2026-10-24.md) verfeinert 13 dieser Modelle weiter und enthält neuere, kleinere Pakete mit eigenen Prüfnachweisen.

Die Spielerfiguren erhalten geformte Visierrahmen, Helmnaht, Brustlinien und zusätzliche Arm-/Beinplatten. Drachen besitzen gewölbte, unterteilte Flügelmembranen mit weichen Knochengewichten sowie zusätzliche Kiefer-/Zehenformen. Phönix und Vogel bekommen geschlossene, gefaltete Federgeometrie. Beim Fuchs bilden Rumpf und Schwanz zusammenhängende gewichtete Flächen; Fellbüschel, Pupillen und Zehen ergänzen die Silhouette. Frosch und Käfer bekommen Zehen-/Haut- beziehungsweise Panzer-/Gliedmaßendetails. Die vier Blocky-Varianten behalten ihre Rasterformen und zwei Farbmaterialien; ihre Normalenoberflächen sind verfeinert.

Fell, Federn, Haut und Chitin verwenden mathematisch erzeugte, eingebettete 512-Pixel-Farb-/Normal-/Rauheitskarten. Vorhandene fotografische Rüstungs-, Stoff- und Schuppenoberflächen bleiben erhalten. Diese Details benötigen keine Haarsimulation. Die 100 Farbpresets bleiben Varianten der vorhandenen Geometrie.

## Tatsächliche Modellvergleiche

| Modell | Vorher | Nachher |
|---|---|---|
| Nexus Scout · Full | ![Scout vorher](characters-animals-2026-10-24/scout-before.png) | ![Scout nachher](characters-animals-2026-10-24/scout-after.png) |
| Fuchs | ![Fuchs vorher](characters-animals-2026-10-24/fox-before.png) | ![Fuchs nachher](characters-animals-2026-10-24/fox-after.png) |
| Neralyth | ![Neralyth vorher](characters-animals-2026-10-24/dragon-before.png) | ![Neralyth nachher](characters-animals-2026-10-24/dragon-after.png) |

Die Bilder stammen aus tatsächlichen Importen der exportierten GLBs in Blender 4.3.2/Cycles CPU. Jedes Paar verwendet dieselbe Kamera, Beleuchtung, gemeinsame Bildgrenzen und Animationszeit. Scout und Fuchs zeigen Idle bei Frame 1, Neralyth Fly bei Frame 7. Es sind Studiobilder der Modelle, keine Konzeptzeichnungen oder Spiel-/Tablet-Aufnahmen. [Renderbericht](characters-animals-2026-10-24/renders.json)

## Geometrie, Animationen und Paketgröße

| Beispiel | Dreiecke vorher | Dreiecke nachher |
|---|---:|---:|
| Scout Full / Mini, je Modell | 31.616 | 41.044 |
| Neralyth | 16.212 | 23.964 |
| Fuchs | 4.382 | 12.360 |
| Vogel | 2.706 | 3.030 |
| Frosch | 4.840 | 11.632 |
| Käfer | 3.322 | 6.362 |

Der [Dateivergleich](characters-animals-2026-10-24/contracts.json) prüft alle 24 Änderungen gegen den vorherigen Stand. Alle bestehenden Knotennamen und die geordnete Knochenliste bleiben erhalten. Die **129 betroffenen Clips behalten sämtliche tatsächlichen Zeit-/Bewegungsdaten**, einschließlich Interpolation und Animationskanälen. Bei den Blocky-Modellen bleiben die Positionen auf dem ursprünglichen 0,1-Meter-Raster und die zwei Farbmaterialien erhalten.

Die bisherigen Modellbudgets wurden nicht angehoben. Die 40 Katalogmodelle bestehen die offizielle [glTF-Prüfung](../../assets/models/models-report.json) mit E0/W0; beide Scouts bestehen die separate [offizielle Prüfung](characters-animals-2026-10-24/pilots.json) und den [Byte-/Skin-/Rig-Test](characters-animals-2026-10-24/pilot-binary.json). Alle 42 GLBs zusammen wachsen von etwa 47,8 auf **58,1 MB**. Zusätzliche Geometrie und Texturen erhöhen Speicher- und Zeichenaufwand; eine Tablet-Messung bleibt erforderlich.

## Tatsächliche Spiel- und Exportprüfungen

- [Godot-Laufzeit](characters-animals-2026-10-24/runtime.json): alle 42 Modelle und 135 nichtleere Clips, zwölf Regionen mit Bodenkontakt, vier Avatare, neun Fähigkeiten, elf Items, Touch-Routing und isolierte Speicherfortsetzung.
- [Kampagne](characters-animals-2026-10-24/campaign.json): zwölf tatsächliche Abschlüsse, 600 Essenz, vier Fortsetzungen in neuen Szenen und alte v1-Spielstände. Positionen und Abklingzeiten sind für den Test gesetzt.
- [Godot/OpenGL](characters-animals-2026-10-24/visual.json): vier tatsächliche Weltaufnahmen und zwölf Regionen in allen drei Profilen; reduzierte Küstenbewegung bleibt bei verschiedenen Spielzeiten pixelgleich. Mesa/llvmpipe, kein physisches Tablet und keine FPS-Abnahme.
- [MJS/Chromium](characters-animals-2026-10-24/browser.json): alle acht gebauten Webregionen, Quest, Touch, Save-Reload und Full-/Mini-Modelle; zusätzlich alle vier Tierarten und Phönix im tatsächlichen Viewer. Keine Konsolen-/HTTP-Fehler oder externen Laufzeitrequests.
- [Unreal-Vorbereitung](characters-animals-2026-10-24/portable.json): die 24 betroffenen Mesh-FBXs und 129 Animations-FBXs wurden tatsächlich neu exportiert. Quellprüfsummen und vorhandene vorbereitete Dateien bestehen; der Unreal-Editor-/Build-Lauf bleibt offen.

Die beiden bekannten OpenGL-Texturfreigabe-Warnungen von jeweils 87.380 Bytes beim Beenden bleiben dokumentiert. Die Modelle bleiben prozedurale Entwicklungsassets; der Pass ist keine Abnahme eines fertigen fotorealistischen Charakterkatalogs oder eines Online-MMORPGs. Die bisherigen Galerien und älteren QA-Bilder zeigen ihre jeweiligen historischen Assetstände.

## Aktualisierte Dateien

Die [signierte Android-APK](characters-animals-2026-10-24/android.json) umfasst **127.052.581 Bytes**, ausschließlich ARM64, Ziel-API 36. Alle 42 Modellressourcen, vier Kataloge und drei Shader sind geprüft. Signatur, Paketkennung und 16-KiB-Ausrichtung bestehen mit derselben Entwicklungsidentität. Der bekannte `themed_icon.xml`-Hinweis der Engine-Vorlage bleibt erhalten. Installation, längere Laufzeit, Bildrate und Temperatur auf dem Xiaomi Pad 7 sind offen.

APK-SHA256: `fd4a815dcef88f3cf14a232d535f2a2ef1a33c92b4209baf6b6f4b78be71828a`.

Die MJS-Distributionen umfassen unkomprimiert **60.613.504 Bytes / 77.791.289 Bytes** für `play` / `full`. Die geprüften ZIPs liegen bei **40.772.458 Bytes / 52.163.002 Bytes**. [Paketprüfsummen](characters-animals-2026-10-24/web-packages.json)

Dateien im Arbeitsbereich: `build/android-godot/Nexo-arm64-debug.apk`, `build/release/Nexo-MJS-play.zip`, `build/release/Nexo-MJS-full.zip`. Ein erneuter kleiner Release-Upload mit der aktuellen CLI-Anmeldung scheitert ebenfalls mit HTTP 401 an `uploads.github.com`; der leere Entwurf wurde entfernt. Es wurde kein Paketdownload veröffentlicht. Die lokalen Prüfungen ersetzen keinen GitHub-CI-Lauf, der zuletzt bereits vor dem ersten Schritt durch Konto-Abrechnung blockiert war. [Quellstand und Belegprüfsummen](characters-animals-2026-10-24/provenance.json)

[Godot](../../godot/README.md) · [Android](../GODOT_ANDROID.md) · [MJS](../WEB_DEPLOY.md) · [Roadmap](../UNREAL_ROADMAP.md)

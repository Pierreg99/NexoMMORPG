# Precision Overdrive · 24.10.2026

Der Pass schärft die futuristische Gestaltung von **13 Modellquellen**: Nexus Scout Full und Mini, Nexo Explorer, acht Drachen und zwei Reittiermodelle. Er verwendet die vorhandenen Rigs und gewöhnliche glTF-PBR-Materialien.

Die Rüstung besitzt geschlossene Paneele mit tatsächlichen Fasen, eine konturierte zwölfseitige Helmschale, geformte Armschienen, Schienbeinplatten und eingelassene Lichtkanäle. Gebürstete Legierung und technisches Gewebe nutzen vier kleine 256-Pixel-Normal-/Rauheitskarten. Die Lichtkanäle sind Geometrie mit begrenzter Emission. Drachen und Reittiere erhalten auf ihre vorhandenen Knochen gewichtete Resonanzmodule. Die übrigen Tiere und Blocky-Alternativen behalten den vorherigen Modellstand.

## Tatsächlicher Vergleich

| Vorher | Precision Overdrive |
|---|---|
| ![Scout vorher](precision-overdrive-2026-10-24/scout-before.png) | ![Scout nachher](precision-overdrive-2026-10-24/scout-after.png) |
| ![Neralyth vorher](precision-overdrive-2026-10-24/dragon-before.png) | ![Neralyth nachher](precision-overdrive-2026-10-24/dragon-after.png) |

Die Bilder rendern die tatsächlichen exportierten GLBs in Blender 4.3.2/Cycles CPU mit 48 Samples. Kamera, Licht, gemeinsame Bildgrenzen und Animationszeit stimmen innerhalb jedes Paars überein. Scout zeigt Idle bei Frame 1, Neralyth Fly bei Frame 7. [Renderbericht](precision-overdrive-2026-10-24/renders.json)

## Präzision und Geometriebudget

Nexus Scout Full, Mini und Explorer benötigen jeweils **21.240 statt 41.044 Dreiecke**, rund 48 % weniger. Klare Paneele ersetzen zahlreiche überlappende Rundformen. Bestehende Modellgrenzen wurden nicht angehoben. Die Paketgrößen sinken dadurch trotz zusätzlicher Resonanzmodule.

Der [Bytevergleich](precision-overdrive-2026-10-24/contracts.json) bestätigt alle 13 geänderten GLBs, bestehende Knotennamen, die unveränderte Knochenreihenfolge und **79 betroffene Animationsclips mit unveränderten tatsächlichen Zeit-/Bewegungsdaten**. Die 40 Katalogmodelle bestehen weiterhin die [offizielle glTF-Prüfung](../../assets/models/models-report.json) ohne Fehler oder Warnungen; beide Scouts bestehen die [separate offizielle Prüfung](precision-overdrive-2026-10-24/pilots.json) und den [Binär-/Skin-Test](precision-overdrive-2026-10-24/pilot-binary.json).

## Spiel- und Exportprüfungen

- [Godot](precision-overdrive-2026-10-24/runtime.json): alle 42 Modellressourcen und 135 Clips, zwölf Regionen, Fähigkeiten, Items, Touch und Speicherfortsetzung.
- [Kampagne](precision-overdrive-2026-10-24/campaign.json): zwölf tatsächliche Abschlüsse, 600 Essenz und Fortsetzungen in neuen Szenen; Positionen und Abklingzeiten sind geskriptet.
- [Godot/OpenGL](precision-overdrive-2026-10-24/visual.json): zwölf Regionen in drei Profilen, vier tatsächliche Weltaufnahmen und unveränderte Küstenpixel bei reduzierter Bewegung. Mesa/llvmpipe, keine Tablet-/FPS-Abnahme.
- [Chromium](precision-overdrive-2026-10-24/browser.json): die gebauten Webregionen und Modelle einschließlich Full/Mini, vier Tierarten und Phönix; Quest, Touch und Save-Reload.
- [Unreal-Vorbereitung](precision-overdrive-2026-10-24/portable.json): neue tatsächliche FBX-Quellen für die 13 Modelle und ihre 79 Clips; portable Regeln und Quellprüfsummen bestehen. Editor-Import und Unreal-Build bleiben offen.

Die bisherigen Hauptlicht-, MSAA- und Effektlichtbudgets bleiben erhalten; es gibt keinen zusätzlichen Laufzeit-Shader. Die zwei bekannten OpenGL-Texturfreigabe-Warnungen beim Beenden und der Android-Vorlagenhinweis bleiben dokumentiert. Physische Installation, längere Spielrunden, Bildrate und Temperatur auf dem Xiaomi Pad 7 sind offen. Diese Arbeiten bleiben ein Entwicklungsschritt an prozeduralen Assets.

## Aktualisierte Pakete

Die [neu exportierte signierte ARM64-Entwicklungs-APK](precision-overdrive-2026-10-24/android.json) umfasst **126.204.141 Bytes**, Ziel-API 36. Alle 42 Modellressourcen, vier Kataloge und drei Shader sind geprüft; Signatur und 16-KiB-Archivausrichtung bestehen mit derselben Entwicklungsidentität. SHA256: `d4a688bc780b04b127c79bcb9678fa3c500963a0f95ffb30dce543831d661543`.

Die gesamten 42 GLB-Quellen schrumpfen von 58.135.692 auf **55.070.700 Bytes**. Die MJS-Nutzdateien umfassen **57.383.752 / 74.726.297 Bytes** für `play` / `full`; die geprüften ZIPs **38.693.853 / 50.104.731 Bytes**. [Paketprüfsummen](precision-overdrive-2026-10-24/web-packages.json)

Die Dateien liegen unter `build/android-godot/Nexo-arm64-debug.apk` und `build/release/Nexo-MJS-{play,full}.zip`. Quellcode und Nachweise werden gepusht; der Release-Dateiupload war zuletzt durch HTTP 401 blockiert. Es wird kein nicht vorhandener Paketdownload angeboten. Die lokalen Tests ersetzen keinen GitHub-CI-Lauf, der zuletzt wegen Konto-Abrechnung nicht starten konnte. [Quellstand und Belegprüfsummen](precision-overdrive-2026-10-24/provenance.json)

[Godot](../../godot/README.md) · [Android](../GODOT_ANDROID.md) · [MJS](../WEB_DEPLOY.md) · [Roadmap](../UNREAL_ROADMAP.md)

# High Voltage · Godot-Grafikpass · 24.10.2026

Dieser Pass verändert die tatsächliche native Darstellung: kühlere Aufhellung für Figuren, abgestimmte Himmels-/Nebelpaletten für alle zwölf Regionen, farbige Energieflächen mit erkennbarer Form und lokale Beleuchtung an Ankern und Portal. Zwei Maßstäbe derselben fotografischen Bodenaufnahme reduzieren die sichtbare Wiederholung; Normalen und Rauheit bleiben erhalten. Die vorhandenen Modelle und Texturen werden weiterverwendet.

Der spätere [Charakter-/Tierpass](CHARACTERS_ANIMALS_2026-10-24.md) ergänzt neue Geometrie-/Oberflächendetails an allen 24 Figuren-/Tiermodellen und aktualisierte Pakete mit eigenen Prüfberichten. Die untenstehenden Vergleiche und die damalige APK dokumentieren diesen früheren Grafikstand.

## Tatsächliches Vorher und Nachher

| Quantum Realms vorher | Quantum Realms nachher |
|---|---|
| ![Vorher](godot-graphics-2026-10-24/quantum-before.png) | ![Nachher](godot-graphics-2026-10-24/quantum-after.png) |

Die Kamera und die gesetzte Landmarkenpose sind gleich. Die Körper-/Leerlaufanimationen laufen für die Aufnahme noch im jeweiligen Engine-Lauf. Im festgelegten Ausschnitt der Quantenkugel sinkt die Zahl nahezu weißer Pixel von 3.538 auf 0; diese [beschreibende Farbmessung](godot-graphics-2026-10-24/comparison.json) dokumentiert die erhaltene Farbe, keinen Fotorealismus- oder Leistungsscore.

| Tideglass vorher | Tideglass nachher |
|---|---|
| ![Wasser vorher](godot-graphics-2026-10-24/tideglass-before.png) | ![Wasser nachher](godot-graphics-2026-10-24/tideglass-after.png) |

Wasser verwendet überlagerte Wellenrichtungen, Normalen, Rauheit und einen Fresnel-Anteil; die Oberfläche reicht bis in die vernebelte Ferne. Es gibt keine neue Tiefentextur, Unterwassersimulation oder Bildschirmraum-Reflexion. Die alte Wasserfassung nutzte Engine-Zeit; die neue verwendet die Spielzeit und friert bei reduzierter Bewegung ein.

![Emberforge mit felsiger Lavakruste und glühenden Rissen](godot-graphics-2026-10-24/lava-after.png)

Lava nutzt die vorhandene fotografische Felsfarbe und Normalen für ihre Kruste. Langsam wandernde Risse erhalten orange-/gelbe Kerne. Das sichtbare Becken beginnt außerhalb des 24-Meter-Bewegungsradius; dies ist eine visuelle Oberfläche, kein neues Schadens- oder Schwimmsystem.

## Leistungseinstellungen und tatsächliche Prüfung

Performance blendet alle vier Effektlichter und das zusätzliche Fülllicht aus und spart die zweite Bodenprobe. Balanced aktiviert zwei Effektlichter, Cinematic vier. Diese lokalen Lichter werfen keine zusätzlichen Schatten. Der bestehende Hauptlicht-/MSAA-Wechsel bleibt erhalten. Die drei neuen Shaderquellen umfassen zusammen 4.344 Bytes; es gibt kein zusätzliches Texturpaket.

Der [OpenGL-Bericht](godot-graphics-2026-10-24/after.json) bestätigt vier tatsächliche Vergleichsaufnahmen und **36 gerenderte Welt-/Profil-Konfigurationen**: alle zwölf Regionen in Performance, Balanced und Cinematic. Er prüft die Licht-/Bodenbudgets und vergleicht tatsächliche Küstenpixel bei Spielzeit 6 und 123: mit reduzierter Bewegung bleiben die Bilder identisch. Für die reine Endworld-Bildprüfung werden ihre Zugangsdaten gesetzt; die tatsächlichen Kampagnensperren prüft der separate Kampagnentest.

```bash
DISPLAY=:93 godot --path godot --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/graphics_capture.gd -- --graphics-dir=/absolute/path/captures
```

Die Tests verwenden Godot 4.6.3 und tatsächliches X11/OpenGL auf Mesa/llvmpipe. Es wurden keine Shader-Kompilierfehler beobachtet. Die beiden bereits bekannten Texturfreigabe-Warnungen von jeweils 87.380 Bytes beim Beenden bleiben offen. Das ist Software-Rendering, kein physisches Xiaomi Pad 7 und keine FPS-, Speicher-, Akku- oder Temperaturabnahme.

Der [Szenen-/Asset-Test](godot-graphics-2026-10-24/runtime.json) besteht weiterhin mit 42 Modellen, 135 Clips, zwölf Regionen, Fähigkeiten, Items, Touch und Speicherfortsetzung. Der [vollständige Kampagnentest](godot-graphics-2026-10-24/campaign.json) besteht weiterhin mit zwölf echten Abschlüssen, 600 Essenz, vier Speicherfortsetzungen und Migration alter v1-Saves. Seine Positionen und Abklingzeiten sind geskriptet.

## Aktualisierte Android-Datei

Die signierte ARM64-Entwicklungs-APK wurde neu exportiert: **121.365.757 Bytes**, Ziel-API 36. Der [Exportbericht](godot-graphics-2026-10-24/android.json) bestätigt alle 42 Modellressourcen, vier Kataloge, drei Shader, Signatur und 16-KiB-Archivausrichtung. Die vorhandene Entwicklungsidentität bleibt erhalten. Der bekannte Hinweis der Godot-Vorlage auf `themed_icon.xml` bleibt im Bericht sichtbar.

SHA256: `ae2db96c37803159e21ea2e33342ae32b53d325cf0f6c28ce5fa3c10a8fded8b`.

Die Datei liegt im Arbeitsbereich unter `build/android-godot/Nexo-arm64-debug.apk`. Quellcode und Belege werden gepusht; der bestehende GitHub-Release-Dateiupload mit HTTP 401 bleibt offen. Die GitHub-CI war zuletzt durch Konto-Abrechnung blockiert; die oben genannten Prüfungen sind lokal ausgeführt. Unreal und MJS erhalten durch diesen nativen Grafikpass keine neue Laufzeitdarstellung. [Quellstände und Belegprüfsummen](godot-graphics-2026-10-24/provenance.json)

[Godot-Projekt](../../godot/README.md) · [Android-Export](../GODOT_ANDROID.md) · [Roadmap](../UNREAL_ROADMAP.md)

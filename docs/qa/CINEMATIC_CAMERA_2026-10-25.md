# Filmische Kamera · 25.10.2026

Der native Godot-Fotomodus ergänzt drei Bildaufbauten: Porträt mit 36°, Ganzkörper mit 48° und Panorama mit 72° Bildwinkel. Die Kamera berücksichtigt die kleinere Scout-Mini-Figur, richtet Figurenaufnahmen zur Vorderseite aus und nutzt weiterhin den vorhandenen SpringArm für Geländekollisionen. Eine langsame Kamerafahrt lässt sich zuschalten; die Option für weniger Bewegung unterdrückt sie.

Idle, Walk und Run können im Stand betrachtet und angehalten werden. Die Modelle und Clips stammen aus Precision Overdrive; dieser Schritt ergänzt ihre Inszenierung im Spiel. Kampf, Interaktionen und horizontale Spielerbewegung sind während des Fotomodus gesperrt. Beim Verlassen werden Blickwinkel, Entfernung und Ausrichtung der vorherigen Spielkamera wiederhergestellt.

![Tatsächliche Porträtaufnahme aus dem Godot-Spiel](cinematic-2026-10-25/portrait.png)

![Tatsächliches Panorama der Quantum Realms](cinematic-2026-10-25/quantum.png)

Der PNG-Export blendet die gesamte Bedienoberfläche, Zielmarkierungen und Gegneranzeigen aus und stellt danach die Bedienelemente wieder her. Dateien werden mit einem eindeutigen Namen unter `user://Screenshots` gespeichert; die Anwendung zeigt den tatsächlichen Speicherpfad. Unter Android liegt dieser Ordner im privaten App-Speicher. Eine automatische Übernahme in die Galerie oder ein Videoexport ist nicht enthalten.

Der [Integrationstest](cinematic-2026-10-25/cinematic.json) besteht mit **26 Prüfungen und vier tatsächlichen PNG-Exporten** in Auralis, Hyper Dimension, Quantum Realms und Devil Haze Sky. Er prüft die tatsächliche Animationswiedergabe/-pause, Kamerafahrt und reduzierte Bewegung, gesperrte Spielaktionen, Kamerawiederherstellung, Vorderseite der Porträtfigur und PNG-Ausgabe. Er verwendet den echten X11/OpenGL-Renderer auf Mesa/llvmpipe. Normaler Spielstand und vorhandene Bilder bleiben erhalten; nur die neu erzeugten Test-PNGs werden nach dem Kopieren entfernt.

```bash
DISPLAY=:96 godot --path godot --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematic_capture.gd
```

Der [Laufzeittest](cinematic-2026-10-25/runtime.json) bestätigt weiterhin 42 Modelle, 135 Clips, zwölf Regionen mit Bodenkontakt, Fähigkeiten, Items, Touch und Speicherfortsetzung. Die [Kampagne](cinematic-2026-10-25/campaign.json) besteht weiterhin mit zwölf Abschlüssen und 600 Essenz; Positionen und Abklingzeiten sind dort geskriptet.

Dies sind Desktop-Software-Renderprüfungen. Physische Tablet-Bedienung, längere Spielrunde, Bildrate und Temperatur bleiben offen. Unreal-Editor und öffentliche MMORPG-Dienste sind durch diese Kamerafunktionen nicht bestätigt. Die MJS-Laufzeit und ihre vorhandenen Pakete sind unverändert.

Die [neu exportierte ARM64-Entwicklungs-APK](cinematic-2026-10-25/android.json) umfasst **126.208.237 Bytes**. Modell-/Katalog-/Shaderpaketierung, Signatur und 16-KiB-Archivausrichtung bestehen. SHA256: `7393f3b84b4880b3e53a14f44acb37a090f948017c6f3cf8e6c1c5ac7c32f510`. Die bekannte Vorlagenwarnung bleibt im Bericht erhalten. Der GitHub-Dateiupload war zuletzt mit HTTP 401 blockiert; es wird kein vorhandener Release-Download behauptet. Lokale Prüfungen ersetzen keinen GitHub-CI-Lauf, der zuletzt wegen Konto-Abrechnung nicht starten konnte. [Quellstand und Prüfsummen](cinematic-2026-10-25/provenance.json)

[Godot](../../godot/README.md) · [Android](../GODOT_ANDROID.md) · [Roadmap](../UNREAL_ROADMAP.md)

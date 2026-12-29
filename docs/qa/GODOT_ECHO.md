# Echo · Godot 0.3.2 für PC und Android

## Ausweichen und kontern

Pariere einen Treffer oder weiche so aus, dass er 40 bis 160 Millisekunden nach Beginn der Rolle eintreffen würde. Im HUD läuft jetzt das Echo drei Sekunden lang. Für den Konter genügt die normale Angriffstaste. Mit der Standardbelegung sind das die linke Maustaste, F, X auf dem Xbox-Controller oder **Angriff** auf dem Touchscreen.

| Angriff | Wirkung bei einem Treffer |
|---|---|
| Antippen | 50 % mehr Nahkampfschaden und einmalig bis zu 15 Ausdauer zurück |
| Halten | Gegner im Umkreis von 4,5 m bleiben 1,8 Sekunden stehen. Bosse sind ausgenommen. |

Ein bezahlter Angriff verbraucht das Echo, auch wenn du verfehlst. Bei zu wenig Ausdauer bleibt es verfügbar. Weitere Paraden erneuern die Frist. Die Wirkung stapelt sich nicht und endet beim Wechsel der Welt oder beim Wiederbeleben.

## Eingabegeräte

Öffne das Menü mit **Esc**, **Start** oder **Menü**. Wechsle den Reiter mit **Bild ↑ / ↓**, **LB / RB** oder durch Antippen. Das Steuerkreuz und der linke Stick bewegen den Fokus. Die Menüsteuerung bleibt unabhängig von der Spielbelegung.

- **Steuerung → Kamera** trennt Maus, rechten Stick und Kameraabstand. Unter **Komfort** findest du unter anderem Zielhilfe, Ton und HUD-Größe.
- **Steuerung → Touch** stellt Wischtempo, Totzone, Stickposition, automatischen Sprint und Linkshändermodus ein. Die Grundbelegung für Slot 3 und 4 wählst du im Reiter **Fähigkeiten**. Ab 0.3.3 lassen sich [zwei Touch-Layouts](GODOT_TOUCH.md) mit eigenen Belegungen speichern.
- **Steuerung → Gamepad** zeigt das aktive Gerät. Bewege beide Sticks, um die Totzone zu prüfen. Die goldenen Kreise markieren sie. Symbole gibt es für Xbox, PlayStation und Nintendo. Weitere von Godot erkannte Controller verwenden das gleiche Belegungssystem.
- **Tasten** trennt Tastatur und Gamepad. Wähle Reise, Kampf oder Spezial. Drücke die Schaltfläche neben einer Aktion und anschließend die neue Taste oder einen Trigger. **Esc** oder **Start** bricht ab. Ein erneuter Druck auf die Schaltfläche bricht ebenfalls ab.

Auf der Tastatur wandert eine bereits belegte Taste zum neuen Befehl. Beim Controller tauschen zwei belegte Aktionen ihre Tasten. Belegst du eine zuvor freie Aktion, wird der alte Befehl frei. Ganz unten kannst du die aktive Geräteart zurücksetzen.

Auf Hybridgeräten verschwindet das Touchfeld bei Eingaben über Tastatur oder Controller, sobald die Finger vom Display sind. Die nächste Berührung bringt es zurück.

| Touch | Stickkontrolle |
|---|---|
| ![Touch-Einstellungen](echo/touch.jpg) | ![Beide Sticks und die Totzone](echo/sticks.jpg) |
| **Tastatur** | **Gamepad** |
| ![Tastaturbelegung beim Erfassen](echo/keyboard.jpg) | ![Aktionen und Tasten beim Xbox-Schema](echo/gamepad.jpg) |

## XInput-Vorlagen

Unter **Steuerung → Gamepad** kannst du die Belegung für Pads ohne Touchpad oder Share-Taste ersetzen. Beide Vorlagen verwenden die Standardbelegung mit folgenden Änderungen.

| Vorlage | Back | Steuerkreuz links | Steuerkreuz rechts |
|---|---|---|---|
| Standard | Fotomodus | Slot 3 | Slot 4 |
| Kampf | Antippen für Nexus-Auge, halten und mit rechtem Stick Overdrive wählen | Slot 3 | Klassenfähigkeit |
| Reise | Weltkarte | Drache rufen | Enterhaken |

Der Fotomodus bleibt unter **Grafik → Anzeige** erreichbar. Eigene Tastenbelegungen kannst du nach der Wahl einer Vorlage ergänzen.

## Grafik

Unter **Profil** wählst du eine der fünf Voreinstellungen oder die Geräteempfehlung. Sie basiert auf Prozessorkernen und verfügbarem Gerätespeicher. Für weniger GPU-Last senke zuerst die 3D-Auflösung. Die Menüs behalten ihre Auflösung. Änderungen an Bildratenlimit, Kantenglättung und 3D-Auflösung aktualisieren den Viewport direkt. Das Sichtfeld ändert nur die Kamera.

Unter **Welt** liegen Detailstufe, Sichtweite, Vegetation, Schatten und Sichtfeld. Unter **Anzeige** findest du den Fenstermodus, VSync, Bildratenanzeige, HUD-Modus, reduzierte Bewegung und Fotomodus.

![Grafikprofil mit Auflösung, Sichtweite und Schatten](echo/graphics.jpg)

## Prüfung

Nach dem [Godot-Import](../../godot/README.md#run-locally) prüft der erste Befehl echte Spielobjekte mit simulierten Eingaben und einem eigenen Testspielstand. Der zweite erzeugt mit einem grafischen Bildschirm fünf Menüaufnahmen in `build/settings/`.

```bash
godot --headless --path godot --script res://tests/settings_test.gd
godot --path godot --resolution 960x540 --fixed-fps 60 --script res://tests/settings_capture.gd
```

Der lokale Testlauf hat 60 Prüfungen bestanden. Die Aufnahmen stammen aus Godot 4.6.3 mit GL Compatibility und Mesa llvmpipe. Die Eingabeprüfungen ersetzen keinen Test mit einem physischen Controller oder Android-Gerät.

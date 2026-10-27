# Drachenflug, Bändigung und Bewegungsfähigkeiten · 27.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering (`godot/tests/dragon_flight_capture.gd`). Es gibt keine Tablet-Aufnahme und keine Bildratenzusage.

[![Drachenflug: Landung, Verfolgerblick, Feueratem und Rolle](dragon-flight-2026-10-27/flight.jpg)](dragon-flight-2026-10-27/flight.jpg)

## Bändigungsitems

| Item | Preis | Herkunft | Wirkung |
|---|---|---|---|
| **Drachenköder** | 60 Gold | Händler, 25 % in freien Truhen | Beruhigt einen rastenden Drachen und beginnt die Bändigung. |
| **Runenzaumzeug** | 220 Gold | Händler, 30 % in Lagertruhen | Bindet den beruhigten Drachen an den Reisenden. |
| **Seelensiegel** | – | Beute des Himmelstyrannen | Ersetzt Köder und Zaumzeug und halbiert die Bändigung auf 2 s. |

Die Werte stehen in `unreal/Content/Data/dragons.json` (`taming`, `riding`) und gelten damit für alle Clients.

## Bändigung

1. Ein Drache muss rasten, also am Boden sitzen. Das gilt für den Regionsdrachen und für Drachen im Flug, sobald sie landen. Im Umkreis von 7 m (plus Körpergröße) erscheint „E / Y · … bändigen“.
2. Der Köder wird verbraucht, das Ritual dauert 4 s. Der Drache bleibt so lange sitzen.
3. Das Ritual bricht ab, wenn der Reisende sich entfernt, angreift oder Schaden nimmt. Der Köder ist dann verloren.
4. Gelingt es, wird das Zaumzeug verbraucht. Der Drache ist dauerhaft gebunden (+150 EP) und wird mit dem Spielstand gespeichert.

## Drachen rufen und reiten

- **Rufen:** `N`, Touch „Drache“ oder Gamepad Y, wenn nichts anderes in der Nähe ist. Der gebundene Drache stößt aus 30 m Höhe herab und landet neben dem Reisenden. Erneutes Rufen schickt ihn fort und ruft die nächste gebundene Art.
- **Aufsteigen:** E / Y. Der Reisende sitzt im Sattel (eigene Reithaltung), und die Kamera wechselt in den Verfolgerblick. Die Sichtweite wächst mit dem Tempo.
- **Flug:**

| Eingabe | Wirkung |
|---|---|
| W / S | Tempo bis 26 m/s |
| Shift | Boost ×1,8 |
| A / D | Kurve mit Schräglage |
| Leertaste | Steigen, bis 220 m über Grund |
| Z | Sinken |

- **Feueratem:** Angriff halten. Ein Kegel von 32° und 18 m (plus Körpergröße) verbrennt Gegner. Der Atem verbraucht 28 % pro Sekunde und lädt sich mit 14 % pro Sekunde wieder auf.
- **Fassrolle:** Ausweichen (C). Ein seitlicher Sprung mit voller Drehung, Abklingzeit 2 s.
- **Grenze:** Geflogen wird bis zum 1,35-fachen Regionsradius, danach dreht der Drache zurück.
- **Absteigen:** Unter 3 m Höhe steigt der Reisende neben dem Drachen ab. Höher springt er mit Schwung ab und kann mit gehaltener Leertaste gleiten. Der Drache landet darunter.

## Bewegungsfähigkeiten

| Fähigkeit | Bedienung | Wirkung |
|---|---|---|
| **Enterhaken** | `B`, Touch „Haken“, Gamepad Y in der Luft | Schießt entlang der Blickrichtung bis 48 m, trifft Gelände, Felsen und Stämme. Das Seil zieht mit 26 m/s heran. Springen lässt los, mit Schwung. Abklingzeit 1,2 s. |
| **Klettern** | In eine Wand laufen | 3,2 m/s aufwärts (Sprint ×1,25), kostet 14 Ausdauer pro Sekunde. Oben zieht sich der Reisende auf die Kante. |
| **Rutschen** | Sprint oder Sinken an steilem Hang | Gleitet die Falllinie hinab, bis 20 m/s. Springen aus dem Rutschen nimmt das Tempo mit. |

Klettern und Rutschen haben eigene Haltungen im Posen-Modifikator (`combat_pose.gd`).

## Prüfungen

- **Syntax:** alle geänderten Skripte bestehen `--check-only`.
- **Smoke-Test:** bestanden, 0 Fehler. Neu geprüft:
  - Kauf von Köder und Zaumzeug.
  - Bändigungshinweis am rastenden Drachen.
  - Ritual mit Verbrauch des Köders; Bindung nach Zeitablauf.
  - Rufen, Aufsteigen, Steigflug.
  - Feueratem verletzt eine Patrouille.
  - Absprung mit Schwung; der Drache landet darunter.
  - Speichern der gebundenen Drachen.
  - Enterhaken trifft und zieht heran.
  - Rutschen am Hang.
  - Klettern an einer Wand mit Ausdauerverbrauch.
  - Speichern und Laden mit Bändigungsitems.
- **`open_world_test`:** bestanden, 760 Prüfungen. **`combat_test`:** bestanden, 53 Prüfungen.

## Grenzen

- **Nur Godot:** Unreal und Unity lesen die neuen Daten, haben aber noch keinen Drachenflug und keinen Enterhaken.
- **Kollision im Flug:** Der Drache kollidiert nur mit dem Gelände, nicht mit Bäumen.
- **Kein Mehrspieler:** Ein Mitreiter oder ein Drachenflug über das Netz ist nicht vorgesehen.
- **Ungemessen:** Bildrate und Bedienbarkeit des Flugs auf dem Tablet.

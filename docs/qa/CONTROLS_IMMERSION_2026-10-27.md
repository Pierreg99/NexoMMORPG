# Steuerung, Waffen und immersives Vollbild · 27.10.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering. Es gibt keine Aufnahme von einem echten Gerät.
- Handyformat 20:9 (1920 × 864): `godot/tests/immersion_capture.gd`
- Waffen: `godot/tests/weapon_capture.gd`

[![Vorher mit Balken, nachher Vollbild, HUD in Ruhe ausgeblendet, Notch](controls-2026-10-27/immersion.jpg)](controls-2026-10-27/immersion.jpg)

*Oben links: vorher mit Seitenbalken. Oben rechts: jetzt randlos. Unten links: immersives HUD in Ruhe. Unten rechts: Oberfläche neben einer (simulierten) Notch.*

## Gefundene Fehler

| Fehler | Ursache | Behebung |
|---|---|---|
| **Touch-Tasten lösten doppelt aus.** Fahrzeug betreten und sofort wieder verlassen, Fahrzeug- und Drachenruf sprangen ein Modell weiter, Fähigkeiten wurden zweimal ausgelöst. | Android erzeugt aus jeder Berührung zusätzlich einen Mausklick (`emulate_mouse_from_touch`). Die Tasten reagierten auf den Finger **und** auf den Klick. | Die Tasten reagieren nur noch auf den Finger (`_touch_action`). Gehaltene Tasten erscheinen gedrückt. |
| **Seitenbalken im Vollbild.** Auf einem 20:9-Handy wurden nur 1728 × 1080 statt 2400 × 1080 Pixel gezeigt. | Das Seitenverhältnis war fest 16:10 (`stretch/aspect = keep`). | Mit `expand` füllt das Bild jedes Format. |
| **Waffen je nach Figur falsch gehalten.** Bei den Explorer-Figuren zeigte die Lanze beim Stoß nach oben, bei den Scouts hing das Schwert mit der Klinge zum Boden. | Der Griff folgte der Achse des jeweiligen Handknochens, und die ist in jedem Rig anders. | Ein einheitlicher Griff für alle Figuren (siehe unten). |
| **Gekaufte Waffen verschwanden.** Plasmaklinge, Gravhammer und Pulsspeer waren nach einem Neustart weg und standen nie im Inventar. | Laden und Inventarliste kannten nur Katalog- und Reichsgegenstände. | Alle Waffen werden gespeichert, geladen und im Inventar zum Anlegen angeboten. |
| **Keine Waffenwahl am Touchscreen.** | Die Wahl ging nur mit T oder dem Steuerkreuz. | Neue Touch-Taste „Waffe · T“. |

## Steuerung

- **Schwebender Stick:**
  - Ein Daumen irgendwo im unteren linken Bereich setzt den Stick unter den Finger. Der Bereich ist 40 % breit und reicht vom oberen Drittel bis zum Rand; die Tasten daneben haben Vorrang.
  - Beim Loslassen kehrt der Stick an seinen Platz zurück.
  - Im Linkshändermodus liegt der Bereich rechts.
  - Vorher musste man den festen Ring treffen; ein knapper Fehlgriff drehte die Kamera.
- **Touch-Tasten:** Eine Berührung löst genau einmal aus. Gehaltene Tasten (Block, Sprint, aufgeladener Angriff) zeigen sich gedrückt.
- **Waffe wechseln:** Die neue Taste „Waffe · T“ schaltet am Touchscreen durch alle Waffen im Besitz.

## Waffen in der Hand

[![Vier Figuren, je Ruhe, Hieb, Ausholen über Kopf, Stoß](controls-2026-10-27/weapons.jpg)](controls-2026-10-27/weapons.jpg)

*Zeilen: Explorer (Block), Explorer, Scout, Mini-Scout. Spalten: Ruhe (Rissklinge), Hieb (Plasmaklinge), Ausholen (Infernoaxt), Stoß (Sternenlanze).*

- **Einheitlicher Griff** (`_weapon_grip`): Er wird aus der Ruhepose jedes Rigs berechnet.
  - Die Klinge tritt auf der Daumenseite aus der geschlossenen Faust, die Schneide liegt entlang des Unterarms.
  - Die Faust sitzt ein Drittel Unterarm hinter dem Handgelenk.
  - Die Waffe behält die Größe der Figur.
- **Importierte Waffen** (Rissklinge, Höllengleve, `_seat_weapon`): Ihre längste Achse wird zur Klingenachse, weg von ihrem eigenen Griffpunkt.
- **Handgelenk:** Beim Stoß knickt es ab, damit die Spitze vorangeht. Neu ist dafür der Knochen `hand_r` in `combat_pose.gd`.

## Immersives Vollbild

- **Randlos:** Das Bild füllt jedes Seitenverhältnis. Auf Android läuft es zusätzlich „edge to edge“, also bis unter die Notch (`screen/edge_to_edge`).
- **Querformat:** Es dreht mit dem Sensor, das Handy darf also auf beiden Seiten liegen.
- **Sicherheitsbereich:** Statusmodul, Menü- und Kartenknopf, Minikarte, Stick, Tasten und Overdrive halten Abstand zu Notch und abgerundeten Ecken (`DisplayServer.get_display_safe_area`).
- **Oberfläche** (Grafik → Oberfläche):
  - **Immer sichtbar:** wie bisher.
  - **Immersiv** (Standard): Nach 4 s Ruhe blenden Statusmodul, Minikarte, Hotbar und Bossleiste in etwa einer Sekunde aus. Kompass, Karten- und Menüknopf sowie Overdrive bleiben schwach sichtbar. Die Touch-Tasten dimmen auf 40 % und bleiben bedienbar.
  - **Kino:** Alles verschwindet; die Touch-Tasten bleiben mit 15 % bedienbar.
- **Sofort zurück** kommt die Oberfläche bei:
  - einem Druck auf eine Taste oder Touch-Taste (Laufen, Kamera und Springen zählen nicht),
  - einem Treffer, einem Angriff, Blocken oder einem erfassten Ziel,
  - einem Gegner näher als 18 m,
  - Leben unter 50 %,
  - einer Interaktion in Reichweite oder dem Menü.

## Prüfungen

- **Smoke-Test:** bestanden. Neu geprüft:
  - Ein echtes Touch-Ereignis über `Input.parse_input_event` löst genau eine Aktion aus; die Tasten ignorieren die Maus.
  - Der schwebende Stick erscheint unter dem Daumen, lenkt beim Ziehen und kehrt beim Loslassen zurück.
  - Die Waffen-Taste wechselt die Waffe.
  - Alle vier Figuren halten Plasmaklinge und Rissklinge quer zum Unterarm im Griff, und alle beugen das Handgelenk.
  - Das Seitenverhältnis ist „expand“.
  - Die Oberfläche hält simulierte Notch-Abstände ein.
  - In Ruhe blendet das HUD aus und die Tasten dimmen.
  - Ein Druck holt das HUD sofort zurück; „Immer sichtbar“ hält es.
  - Gekaufte Waffen überstehen Speichern und Laden.
- **Weitere Tests:** `combat_test`, `campaign_test` und `open_world_test` sind bestanden.

## Grenzen

- **Nicht auf echtem Gerät getestet:**
  - edge to edge, die echten Notch-Abstände und die Drehung mit dem Sensor,
  - Vibration und das Gefühl des schwebenden Sticks.
- **Kino-Modus:** Er zeigt das Leben erst bei Gefahr (Treffer, Gegner nah, unter 50 %).
- **Griff:** Er setzt eine Ruhepose mit hängenden oder seitlich gestreckten Armen voraus. Das gilt für alle vier Figuren; fremde Rigs mit anderer Ruhepose wären zu prüfen.
- **Mausklicks:** Auf Geräten mit Touchscreen und Maus reagieren die Touch-Tasten nicht mehr auf Mausklicks.

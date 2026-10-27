# Vollbild, Grafikprofile für Android und PC, Controller im Menü · 27.10.2026

Godot 4.6.3, GL Compatibility. Die Bilder sind echte X11/OpenGL-Aufnahmen des Menüs (`godot/tests/menu_capture.gd`, 1280 × 720). Es gibt keine Tablet-Aufnahme und keine Bildratenzusage.

[![Grafik-Seite und Controller-Abschnitt](display-2026-10-27/menu.jpg)](display-2026-10-27/menu.jpg)

## Anzeige

| Plattform | Auswahl im Menü (Grafik → Anzeige) | Kurzbefehl |
|---|---|---|
| PC | Fenster · Vollbild (randlos) · Exklusives Vollbild | `F11` oder `Alt+Enter` wechselt zwischen Fenster und Vollbild |
| Android | Mit Systemleisten · Vollbild (immersiv) | – |

Android startet immersiv wie bisher. Die Wahl wird gespeichert.

## Grafikprofile

| Profil | Detailstufe | 3D-Auflösung | Bildraten-Limit | Kantenglättung |
|---|---|---|---|---|
| Akku · Android | Niedrig | 60 % | 30 | aus |
| Mobil · Android | Niedrig | 80 % | 60 | aus |
| Ausgewogen · Android-Oberklasse | Mittel | 90 % | 60 | 2× |
| Hoch · PC | Hoch | 100 % | 60 | 2× |
| Ultra · PC | Hoch | 100 % | unbegrenzt | 4× |
| Benutzerdefiniert | jede Einstellung einzeln | | | |

- **Einzelwerte:** Jede Einstellung lässt sich einzeln ändern: Detailstufe, 3D-Auflösung (50–100 %), Bildraten-Limit (30, 45, 60, 90, 120, unbegrenzt), Kantenglättung (aus, 2×, 4×). Dazu kommen VSync und eine Bildratenanzeige oben in der Mitte. Wer etwas von Hand ändert, landet im Profil „Benutzerdefiniert“.
- **Detailstufe:** Sie steuert wie bisher Schatten und Schattenreichweite, Vegetationsdichte, Sichtweite (2,6 / 5 / 8 km), Wasser, Himmel, Leuchten und Zusatzlichter.
- **Erster Start:** Das Profil richtet sich nach dem Gerät.
  - Android: Ab 8 Kernen und 7 GB Speicher gilt „Ausgewogen“, ab 4,5 GB „Mobil“, sonst „Akku“.
  - PC: Ab 8 Kernen gilt „Hoch“, sonst „Ausgewogen“.
  - Das Menü zeigt das erkannte Gerät und die Empfehlung.
- **Alte Spielstände:** Sie behalten ihre Detailstufe als „Benutzerdefiniert“.

## Controller

**Im Menü:**
- **Bedienung:** LB/RB wechselt die Reiter, Steuerkreuz oder Stick wählt aus, A bestätigt, B geht zurück, Start schließt.
- **Hinweisleiste:** Eine Leiste unter den Reitern zeigt das, solange ein Controller benutzt wird.
- **Scrollen:** Jede Seite scrollt zum gewählten Element, auch weit unten.
- **Fokus:** Ein cyanfarbener Rahmen zeigt den Fokus auf Knöpfen, Auswahllisten, Häkchen und Reitern. Beim fokussierten Schieberegler leuchten Beschriftung und Leiste golden. Vorher waren Häkchen und Regler ohne sichtbaren Fokus.

**Neue Einstellungen (Steuerung → Controller):**

| Einstellung | Wirkung |
|---|---|
| Stick-Totzone (5–45 %) | gilt für Bewegung, Menünavigation und den rechten Kamerastick |
| Vibration und Stärke | Controller rumpelt bei erlittenen Treffern, schweren eigenen Treffern und der Landung nach dem Schwebesprung. Beim Touch-Spiel auf Android vibriert das Handy; dafür hat die APK die Vibrationsberechtigung. |
| Tastensymbole: Automatisch · Xbox · PlayStation · Nintendo | **Automatisch** erkennt den Controller am Namen. Die Wahl gilt für Aktionshinweise, Hilfetext und Hinweisleiste. **PlayStation:** Kreuz, Kreis, Quadrat, Dreieck, L1/R1/L2/R2, Options, Share. **Nintendo:** Beschriftung nach Position, also unten B und rechts A, dazu ZL/ZR, + und −. Die Schrift Exo 2 hat keine PlayStation-Symbole, deshalb Wörter. |

## Prüfungen

- **Smoke-Test:** bestanden. Neu geprüft:
  - Das Akku-Profil senkt Detail, 3D-Auflösung, Bildrate und Kantenglättung; das Ultra-Profil hebt sie, und das Menü zeigt es an.
  - Eine Änderung von Hand macht das Profil benutzerdefiniert.
  - Das Gerät schlägt ein Profil vor.
  - Alle neuen Einstellungen sind im Menü.
  - F11 wechselt den Anzeigemodus.
  - Die Bildratenanzeige erscheint.
  - PlayStation- und Nintendo-Beschriftungen stimmen.
  - Die Totzone erreicht die Eingabeaktionen.
  - Jede Menüseite folgt dem Fokus.
  - Der Gamepad-Fokus landet auf der offenen Seite.
  - Die Hinweisleiste erscheint.
- **`combat_test`:** bestanden. **`open_world_test`:** bestanden.

## Grenzen

- **Nicht auf echter Hardware getestet:** Der Wechsel des Anzeigemodus und VSync laufen in der Testumgebung ohne echtes Fenster. Immersiv an und aus auf Android, Vibration und Controller-Erkennung brauchen ein Gerät.
- **3D-Auflösung:** Die Skalierung ist bilinear. FSR gibt es im GL-Compatibility-Renderer nicht.
- **Controller-Belegung:** Sie ist fest. Neu belegen lässt sich nur die Tastatur.

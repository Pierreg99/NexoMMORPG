# Kurven, Tastenlogik, Leistung und Grafikvariablen · 08.11.2026

Godot 4.6.3, GL Compatibility. Bilder: echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering (`godot/tests/turning_capture.gd`, 1280 × 720). Leistungswerte: headless gemessene Skriptzeit, kein Gerät. Es gibt keine Aufnahme und keine Messung auf einem echten Gerät.

## Auto: links und rechts

[![Hover-Auto in der Rechtskurve: Verfolgerkamera und von vorn](vehicle-feel-2026-11-08/car-turn.jpg)](vehicle-feel-2026-11-08/car-turn.jpg)

Vorher wirkte die Lenkung ruckartig:
- Die Lenkung sprang mit der Taste sofort auf voll.
- Die Schräglage hing nur am rohen Lenkwert.
- Düsen, Fahrer und Kamera reagierten nicht auf die Kurve.

Jetzt (`scripts/vehicles.gd`):
- **Lenkung setzt weich ein:** 5,5 pro Sekunde zum Ziel, 8 pro Sekunde zurück zur Mitte. A/D wirkt dadurch wie ein analoger Stick, ohne spürbare Verzögerung.
- **Schräglage nach Kurvenkraft:** Gierrate × Tempo, höchstens 0,3 rad, in die Kurve hinein. Langsames Rangieren neigt kaum, schnelle Kurven deutlich.
- **Nase führt:** Der Rumpf dreht sich leicht in die Kurve, bevor das Auto folgt.
- **Fahrer lehnt sich mit:** etwas weiter als der Rumpf.
- **Äußere Düsen schieben stärker:** In der Rechtskurve flammt die linke Düse länger, in der Linkskurve die rechte.
- **Blick in die Kurve:** Die Verfolgerkamera schaut leicht in die Kurve hinein.
- **Touch-Stick:** eine kleine Geradeaus-Zone (±4,6°), dann eine Kennlinie, die nahe der Mitte fein und bei 90° voll lenkt.

## Flugzeug: koordinierte Kurven

[![Flugzeug in der Rechtskurve: Verfolgerkamera und von vorn](vehicle-feel-2026-11-08/plane-turn.jpg)](vehicle-feel-2026-11-08/plane-turn.jpg)

Vorher drehte das Flugzeug sofort mit der Eingabe und legte sich erst danach in die Kurve.

Jetzt (`scripts/aircraft.gd`):
- **Erst Schräglage, dann Kurve:** Der Knüppel bestimmt die Schräglage (bis 0,45–0,8 rad je nach Tempo), und das Flugzeug dreht mit seiner Schräglage. Es rollt also erst ein, schwenkt dann herum und rollt beim Loslassen wieder aus. Einrollen geht mit 2,2 rad/s, ausrollen mit 3,0 rad/s.
- **Langsam wie ein Senkrechtstarter:** Bis 4 m/s dreht es direkt auf der Stelle, bis 20 m/s geht das schrittweise in die koordinierte Kurve über.
- **In der Kurve:**
  - Die Nase hebt sich leicht, wie beim Durchziehen.
  - Bei harten Kurven entstehen Kondensstreifen an den Flügelspitzen.
  - Das äußere Triebwerk schiebt stärker.
  - Die Kamera blickt in die Kurve.
- **Landen-Knopf:** In der Luft landet die Aktionstaste (E/Y bzw. „Aussteigen“ auf dem Touch-Pad) das Flugzeug, statt nur einen Hinweis zu zeigen.
  - Es bremst und sinkt; oben schneller, nahe am Boden in normalem Tempo.
  - Nochmaliges Drücken oder Steigen bricht die Landung ab.
  - Am Boden meldet es „Gelandet · E / Y aussteigen“.

## Leistung

Skriptzeit pro Physikschritt beim Fahren durch das Lager von Auralis: 600 Schritte headless, gemessen mit `godot/tests/frame_profile.gd`, je zwei Läufe vor und nach der Änderung.

| Bereich | vorher | nachher |
|---|---|---|
| HUD-Aktualisierung | 1,04–1,09 ms | 0,28–0,30 ms |
| Patrouillen | 0,86–0,91 ms | 0,29–0,39 ms |
| Anker-Wächter | 0,39 ms | 0,19–0,23 ms |
| Auto-Physik | 0,17–0,19 ms | 0,13–0,18 ms |
| **Spiellogik gesamt** | **2,54–2,57 ms** | **0,93–1,12 ms** (rund 60 % weniger) |

- **HUD:** Texte, Leisten und Kompassmarken werden 12-mal pro Sekunde neu aufgebaut statt in jedem Physikschritt (60 Hz). Kompass-Richtung, Treffer-Vignette und Titel-Einblendung laufen weiter in jedem Schritt.
- **Ferne Patrouillen und Wächter:** Weiter als 150 m entfernt ruhen sie und werden zweimal pro Sekunde geprüft statt 60-mal.
- **Beschriftungen:** Gegnerbeschriftungen werden nur noch innerhalb von 34 m formatiert; sichtbar sind sie ohnehin erst unter 30 m.

## Erweiterte Grafikvariablen

[![Grafik-Einstellungen mit Sichtweite, Vegetationsdichte und Schatten](vehicle-feel-2026-11-08/graphics-settings.jpg)](vehicle-feel-2026-11-08/graphics-settings.jpg)

Bisher steuerte die Detailstufe Schatten, Vegetation und Sichtweite gemeinsam. Neu lassen sie sich einzeln einstellen; „Auto“ folgt weiter der Detailstufe (`scripts/display.gd`):

| Einstellung | Werte |
|---|---|
| Sichtweite | Auto · 1,5 km · 2,6 km · 5 km · 8 km (Geländehorizont und Sichtgrenze der Kamera) |
| Vegetationsdichte | Auto · spärlich (35 %) · licht (65 %) · normal · dicht (130 %); gilt für Bäume, Büsche und Bodenpflanzen |
| Schatten | Auto · aus · nah (50 m, scharf) · weit (140 m) |
| Sichtfeld | 55°–80° zu Fuß; Fahrzeuge weiten es mit dem Tempo von hier aus |

- Jede Änderung macht das Profil „Benutzerdefiniert“.
- Ein Grafikprofil setzt Sichtweite, Vegetationsdichte und Schatten wieder auf „Auto“. Das Sichtfeld behält seinen Wert.
- Eine neue Vegetationsdichte lässt die Pflanzen sofort neu wachsen.

## Prüfung

Der Smoke-Test (`--smoke-test`) prüft unter anderem:

**Auto**
- Die Lenkung setzt weich ein.
- Rechtskurve: Neigung nach rechts, die Nase führt, die äußeren Düsen flammen.
- Der Touch-Stick fährt nahe der Mitte geradeaus und lenkt darum herum feiner.

**Flugzeug**
- Erst Schräglage, dann Kurve.
- Loslassen rollt die Flügel gerade.
- Der Knopf startet die Landung, das Flugzeug landet.

**Grafik**
- Sichtweite setzt den Horizont.
- Schatten lassen sich ausschalten, die Vegetation ausdünnen.
- Das Sichtfeld gilt zu Fuß.
- „Auto“ folgt wieder der Detailstufe.

**Leistung**
- Der HUD-Text wird nicht in jedem Takt neu gebaut.
- Ferne Patrouillen ruhen.

`combat_test`, `campaign_test`, `open_world_test`, `worldscale_test` und `rules_test` bestehen.

## Grenzen

- Fahrgefühl und Bildrate sind nicht auf einem Gerät gemessen. Die Skriptzeiten stammen aus einem headless-Lauf ohne Rendering; auf einem Telefon ist GDScript langsamer, die Verhältnisse sollten aber gelten.
- Das Hover-Auto hat keine Räder, die einschlagen; die Kurve zeigen Rumpf, Düsen und Fahrer.
- Der Drache behält seine bisherige Kurvensteuerung.

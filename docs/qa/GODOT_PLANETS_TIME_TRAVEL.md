# Planeten und Zeitreisen in Godot

Im Godot-Client gibt es **24 Welten**. Die zwölf Kampagnenregionen, sechs weiteren Reiche und sechs Planeten sind über 27 Weltenwege verbunden. Vier neue Planeten ergänzen Mond Selene und Xeno Prime. Jeder Planet hat ein eigenes Höhenfeld und eine Geschichte über drei Epochen. Die Zeitreise verändert Licht, Wetter, Zeitanker und den Zustand der Schauplätze. Kampagne und Inventar bleiben erhalten.

![Borealis IX und Ferrum oben, Thalassa und Vespera unten](planetary-expeditions/worlds.jpg)

Oben stehen die Parabolantenne im Eis von Borealis IX und der Schmelzturm von Ferrum. Unten sieht man das Leuchtfeuer von Thalassa und das bewegliche Planetenmodell über Vesperas Sonnenuhr.

![Die Kuppeln von Mond Selene und die Sporenlandschaft von Xeno Prime](planetary-expeditions/originals.jpg)

## Den ersten Sprung machen

1. **Menü → Reise → Zeitreise** öffnen. Das geht mit der Maus, per Touch oder mit Steuerkreuz und A auf dem Xbox-Controller.
2. Einen Planeten und eine Epoche wählen. Erst **Sprung** wechselt die Welt. Die große Vorschau zeigt Datum, Ort und erledigte Schritte. Bei wenig Platz bleibt das kleine Planetenbild im Menü.
3. Der Anzeige **Zeitanker** folgen. Die [Karte](planetary-expeditions/map.jpg) zeigt den Ort. Im Reisemenü lässt sich die Kamera auch auf den aktuellen Anker ausrichten.
4. Zu Fuß in höchstens 5,5 Metern Entfernung mit **E**, **Y** oder **Aktion** interagieren. Eine zweite Interaktion führt zur nächsten Aufgabe. Wer zuerst in die Zukunft springt, kann vom Anker zur fehlenden Epoche zurückreisen.

![Sternenkarte mit drei Stationen auf Borealis IX und geöffneter Reiseauswahl](planetary-expeditions/chart.jpg)

| Planet | Schwerkraft | Geschichte | Vergangenheit | Gegenwart | Zukunft |
|---|---:|---|---|---|---|
| Mond Selene | 0,38 g | Die letzte Übertragung | Landekapsel · −86 Jahre | Funkmast | Mondarchiv · +144 Jahre |
| Xeno Prime | 1,12 g | Der schlafende Schwarm | Sporennest · −310 Jahre | Wurzelknoten | Blütenkelch · +65 Jahre |
| Borealis IX | 0,72 g | Stimmen im Eis | Bohrplatz · −420 Jahre | Eisarchiv | Nordantenne · +150 Jahre |
| Ferrum | 1,31 g | Die kalte Esse | Kühlventil · −59 Jahre | Gussform | Schlackentresor · +280 Jahre |
| Thalassa | 0,84 g | Vor der großen Flut | Muschelbank · −137 Jahre | Linsenfassung | Hafenfeuer · +76 Jahre |
| Vespera | 0,58 g | Neunzig Nächte | Sonnenstein · −720 Jahre | Meridian | Sternenkammer · +90 Jahre |

![Die drei Zeitanker von Borealis IX am Bohrplatz, im Eisarchiv und an der Nordantenne](planetary-expeditions/anchors.jpg)

Auf Borealis IX versiegelst du den Eiskern, entschlüsselst später die Aufzeichnung und empfängst in der Zukunft den Ruf der verschollenen Expedition. Der Abschluss bringt einmalig 90 Gold, 120 Basis-EP und ein Material des Planeten. Bei vollem Stapel oder am Goldlimit bleibt die letzte Aufgabe offen. Der lokale Spielstand vermerkt Welt, Epoche und den Schritt jeder Geschichte. Ältere Spielstände beginnen in der Gegenwart.

## Gelände und Licht im Vergleich

Die linke Hälfte zeigt jeweils [den Ausgangsstand vor der Landschaftsüberarbeitung](https://github.com/Pierreg99/NexoMMORPG/commit/2ad2913e934d2e78fe9062b325eac488be20e0cd), die rechte den neuen Stand. Die Kamera, die Tageszeit und das Profil **Hoch** sind für jedes Paar gleich. Die Bilder stammen aus dem Spiel. Für die Dokumentation wurden sie nebeneinandergestellt und als JPEG gespeichert.

| Auralis Basin · Gras, Berge und gestaffelte Vegetation |
|---|
| ![Auralis vorher und nachher](planetary-expeditions/basin.jpg) |
| **Auralis · Rinde, Blattwerk und Bodenkontakt** |
| ![Wald vorher und nachher](planetary-expeditions/woodland.jpg) |
| **Frostspire · verschneite Nadelzweige und Fels** |
| ![Gebirgspass vorher und nachher](planetary-expeditions/pass.jpg) |
| **Tideglass · Belichtung, Wasserkante und Luftperspektive** |
| ![Küste vorher und nachher](planetary-expeditions/coast.jpg) |

![Flaches Wasser mit Schaum am Ufer von Tideglass](planetary-expeditions/tideglass.jpg)

Die niedrigste Detailstufe spart Tiefenabfragen für das Wasser. Ab der mittleren Stufe folgen Schaum und Uferfarbe der Wassertiefe. Die höchste Detailstufe ergänzt Reflexionen aus dem gerenderten Bild. Objekte außerhalb des Bildes können in diesen Reflexionen fehlen. [Quellen und Prüfsummen der Landschaftstexturen](../../godot/landscape/manifest.json) · [Lizenzen](../../godot/THIRD_PARTY_ASSETS.md)

## Messungen

Godot 4.6.3 Standard, GL Compatibility, Linux x86-64, Mesa llvmpipe mit LLVM 19.1.7, X11. Pro Ansicht wurden die Zähler des RenderingServer bei 960 × 600 Pixeln ausgelesen. **Akku** und **Ausgewogen** sind hier Einstellungen des Desktop-Renderers. Die Werte hängen vom Renderpfad und den geladenen Ressourcen ab. Sie liefern keine Bildraten oder Temperaturmessungen auf Android.

| Ansicht | Primitive vorher → nachher | Zeichenaufrufe vorher → nachher |
|---|---:|---:|
| Hoch · Becken | 1.619.808 → 1.176.016 | 938 → 945 |
| Hoch · Wald | 4.300.993 → 3.419.641 | 3.021 → 3.027 |
| Hoch · Pass | 704.210 → 541.558 | 784 → 791 |
| Hoch · Küste | 288.283 → 265.471 | 382 → 385 |
| Akku · Becken | 294.613 → 282.253 | 181 → 181 |
| Akku · Wald | 506.327 → 471.587 | 544 → 544 |
| Akku · Pass | 128.793 → 127.893 | 150 → 150 |
| Akku · Küste | 75.507 → 75.507 | 118 → 118 |

Auf **Hoch** kamen je Ansicht drei bis sieben Zeichenaufrufe hinzu. Auf **Akku** blieb ihre Anzahl in allen vier Ansichten gleich. Die gemeldeten Texturbytes gingen dort in jeder Ansicht zurück. [Alle zwölf Messpaare mit Kameraposition und Texturspeicher](planetary-expeditions/frames.json)

## Nachprüfen

Die [Build-Anleitung für PC und Android](../../godot/README.md) beschreibt Vorbereitung, Import, Archiv und APK. Nach dem Import laufen die folgenden Befehle im Stammordner. Die beiden Bildserien brauchen einen aktiven OpenGL-Bildschirm. Für den Vergleich auf dem alten Stand dieselbe Datei `landscape_profiles.gd` in dessen Testordner kopieren und eine eigene Ausgabe wählen.

```bash
godot --headless --path godot --script res://tests/chronicle_test.gd
godot --headless --path godot --script res://tests/map_travel_test.gd
godot --headless --path godot --script res://tests/landscape_test.gd
godot --path godot --audio-driver Dummy --resolution 960x600 --fixed-fps 60 \
  --script res://tests/landscape_profiles.gd -- --profiles=3,2,0 --out="$PWD/build/frames"
godot --path godot --audio-driver Dummy --resolution 960x600 --fixed-fps 60 \
  --script res://tests/expedition_capture.gd -- --out="$PWD/build/sites"
godot --path godot --audio-driver Dummy --resolution 1280x800 --fixed-fps 60 \
  --script res://tests/expedition_capture.gd -- --shots=chart,map --out="$PWD/build/menu"
```

- Der Zeitreisetest lädt 18 Planetenszenen, prüft die Anker, die Reihenfolge der Aufgaben, Eingaben, Belohnungsgrenzen und die Fortsetzung nach einem Neustart. Die Eingaben sind simuliert.
- Der Kartentest prüft Auswahl, Orientierung, Positionen der Beschriftungen und Schließen. Der Geländetest wechselt zwischen den Profilen und prüft Wasser, Vegetation und Schatten.
- Der Kampagnentest umfasst zwölf Regionen und 600 Essenz. Der Worldscale-Test läuft in jeder der 24 Welten zu drei Wächtern und einem Portal. Die Rauchprobe prüft unter anderem die Bodenberührung, Modelle und einen getrennten Spielstand.
- Auf echten Geräten bleiben die Bedienung mit mehreren Fingern, längere Spielsitzungen, Speicherbedarf und Wärmeentwicklung zu prüfen. Für Windows ist ein zusätzlicher Test auf nativem Windows sinnvoll.

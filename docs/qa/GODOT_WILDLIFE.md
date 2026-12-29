# Wildtiere in NEXO 0.3.4

[![Hirsch, Hirschkuh und geflecktes Kalb in Auralis](wildlife/family.jpg)](wildlife/family.jpg)

## Tiere finden und beobachten

In Auralis findest du einen Fuchs nahe dem Lager. Etwas weiter draußen grasen Rothirsche. Geh langsam auf die Tiere zu. Sie unterbrechen die Futtersuche und wenden sich dir zu. Wenn du rennst oder angreifst, reagieren sie früher. Schon ein erschrockenes Kalb kann die ganze Herde zur Flucht bewegen. Das am stärksten bedrängte Tier gibt die Fluchtrichtung vor. Die Hirschkuh verlangsamt ihren Lauf, wenn das Kalb zurückfällt. Mit kurzen Sprints schließt es wieder auf. Halte Abstand, dann beruhigen sich die Tiere und suchen wieder Futter.

| Ort | Was sich beobachten lässt |
|---|---|
| Auralis und Verdant | Der Fuchs schnuppert am Boden. Das Kalb folgt der Hirschkuh. Nur der ausgewachsene Hirsch trägt ein Geweih. |
| Frostspire und Borealis | Das helle Winterfell lässt die dunklen Pfoten und die Augen des Fuchses hervortreten. |
| Tideglass, Umbral und Thalassa | Der Juwelfrosch streckt beim Absprung die Hinterbeine. Nachts hörst du in seiner Nähe kurze Doppelrufe. |
| Emberforge und Ferrum | Beim Hornkäfer bilden je drei Beine ein Stützdreieck. Seine Fühler bewegen sich einzeln. |
| Über dem Lager | Greiffalken wechseln zwischen Flügelschlägen und Gleitflug. Tagsüber kannst du einen Ruf über dir hören. |

In jeder Welt gibt es fünf frei laufende Tiere, vier Falken sowie ein kleines Tier und ein Reittier im Lager. In zwölf Welten kommt eine dreiköpfige Hirschfamilie dazu. Bis zu drei der fünf Einzeltiere können beim Erkunden abseits des Lagers auftauchen. Dafür verwendet das Spiel Tiere außerhalb der Sichtweite wieder. Die Herde bleibt im Gebiet um das Lager.

Die Tiere gehören zur lokalen Spielwelt. Sie sind friedlich und bringen keine Kampfbeute. Die Darstellung der beiden Reittiere im Lager ändert die Drachensteuerung nicht.

## Fotografieren auf PC und Android

1. Öffne auf der Oberfläche zu Fuß mit **H** oder unter **Menü → Grafik → Anzeige → Fotomodus** die Kamera. Am Xbox-Controller ist standardmäßig die Ansichtstaste belegt.
2. Unter **Motiv** stehen deine Figur und die Tiere im Umkreis von 55 Metern, nach Entfernung sortiert. Wähle zum Beispiel **Hirschkalb**. Der Fotomodus hält Bewegung und Pose fest. Namen, Wegweiser und schwebende Kampftexte verschwinden aus dem Bild.
3. **Porträt** richtet sich nach dem Kopf, auch beim Grasen. **Ganzkörper** und **Panorama** zeigen mehr Umgebung. Ziehe auf dem Touchscreen, halte die rechte Maustaste oder drehe den rechten Stick.
4. **Ausblenden** versteckt das Aufnahmefeld. **Einblenden** holt es zurück. **PNG ohne Bedienelemente speichern** speichert unter `user://Screenshots`. **Zum Spiel** stellt die vorherige Kamera wieder her.

| PC | Profil „Mobil · Android“ auf dem PC |
|---|---|
| [![Fuchs im Fotomodus am Lager](wildlife/photomode.jpg)](wildlife/photomode.jpg) | [![Fuchs mit mobilem Detailgrad und Bodenschatten](wildlife/photomode-mobile.jpg)](wildlife/photomode-mobile.jpg) |

**Steuerung → Komfort → Umgebung** regelt auch die Tierlaute. Ein gemeinsamer 3D-Audiokanal spielt die vier kurzen Rufe am Ort des Tieres ab. Zwischen zwei Rufen liegen mindestens fünf Sekunden. Menü, Fotomodus und Reisen unterbrechen die Rufe.

**Grafik → Anzeige → Weniger Umgebungsbewegung** hält die Tiere an. Beim Fortsetzen beginnen sie an derselben Stelle. Wenn du die Grafikstufe wechselst, bleiben Fellvariante und Skelett erhalten.

## Aus der Nähe

Die linke Spalte zeigt den Quellstand [8bbc503](https://github.com/Pierreg99/NexoMMORPG/commit/8bbc503fdce5adb411859b7afd06d64983dd5af5). Rechts stehen dieselben Kamerapositionen und Zeitpunkte mit den neuen Modellen. Die Szene verwendet den Boden und das Licht von Auralis um 14 Uhr. Die Tiere wurden für diesen Vergleich gezielt platziert. Die beiden Bilder des Fotomenüs oben zeigen den tatsächlichen Lagerfuchs.

| Vorher | 0.3.4 |
|---|---|
| ![Fuchskopf vor dem Umbau](wildlife/portrait-before.jpg) | ![Augen, Tasthaare und Ohren des neuen Fuchses](wildlife/portrait.jpg) |
| ![Hirsch in der alten Schrittpose](wildlife/stag-before.jpg) | ![Rothirsch mit verzweigtem Geweih und gespaltenen Hufen](wildlife/stag.jpg) |
| ![Bisherige Flügel des Falken](wildlife/falcon-before.jpg) | ![Greiffalke mit durchgehender Tragfläche und überlappenden Federn](wildlife/falcon.jpg) |

| Bewegung | Detail |
|---|---|
| ![Hirsch beim Galopp](wildlife/gallop.jpg) | ![Greiffalke im Gleitflug](wildlife/glide.jpg) |
| ![Juwelfrosch im Sprung](wildlife/leap.jpg) | ![Schwimmhäute und waagerechte Pupillen](wildlife/frog.jpg) |
| ![Hornkäfer mit zwei Flügeldecken](wildlife/shell.jpg) | ![Fuchs mit mobilem Detailgrad](wildlife/portrait-mobile.jpg) |
| ![Glutläufer mit Mähnenkamm](wildlife/ember.jpg) | ![Gezeitenläufer mit Schwanzflosse](wildlife/tide.jpg) |

## Messungen

Die Godot-Szene nutzt zwei Geometriestufen. Gezählt wurden Dreiecke aus den Indexpuffern und sichtbare Mesh-Oberflächen pro Modell. Die zwei mobilen Profile verwenden die niedrigere Stufe. Hirschkuh und Kalb teilen sich das Modell ohne Geweih.

| Modell | Niedrig | Mittel und hoch | Oberflächen |
|---|---:|---:|---:|
| Fuchs | 3.007 | 6.842 | 3 |
| Rothirsch mit Geweih | 3.299 | 6.442 | 3 |
| Greiffalke | 1.634 | 2.158 | 4 |
| Juwelfrosch | 1.996 | 3.100 | 3 |
| Hornkäfer | 1.376 | 3.004 | 3 |
| Glutläufer | 3.517 | 7.304 | 3 |
| Gezeitenläufer | 3.331 | 6.700 | 4 |

Nahe Tiere erhalten auf jedem Physikschritt eine neue Pose. In der Ferne werden Gelenke seltener aktualisiert. Die automatische niedrige Grafikstufe zeichnet die weichen Bodenschatten als ein gemeinsames MultiMesh. Bei explizit abgeschalteten Schatten sowie bei echten Schattenkarten entfällt diese Zusatzzeichnung.

Der isolierte Gelenktest bewegte 14 Tiere über 600 Schritte je Durchlauf nach 120 Schritten zum Aufwärmen. Der mittlere der drei Laufmediane lag vorher bei 494 µs und danach bei 506 µs pro Schritt für alle 14 Tiere. Die entsprechenden Werte für das 95. Perzentil lagen bei 1.190 und 1.292 µs. Die Laufzeiten schwankten auf dem geteilten Linux-Rechner. Diese Messung erfasst ausschließlich die Aktualisierung der Posen ohne Grafik, Wegwahl und übrige Spielwelt.

Der Fußtest prüft alle vier Beine der vier Vierbeiner an 33 Stellen der Standphase im Schritt und im Galopp. Auf einer ebenen Geraden blieb die Abweichung unter einem Millimeter. Im Gelände richtet sich der Körper nach der lokalen Neigung. Einzelne Hufe können an steilen Kanten vom Boden abweichen.

Der Fluchttest nähert sich dem Kalb in jeder der zwölf Hirschwelten aus wechselnder Richtung. Nach 5,2 Sekunden zieht sich die Figur zurück. Der Test misst elf Sekunden lang den Abstand zwischen Mutter und Kalb, prüft den Platz zwischen den Tieren und beobachtet, ob sich die Herde beruhigt. Im Testlauf betrug der größte Abstand in Auralis 2,90 Meter und in Celestial 9,86 Meter. In allen zwölf Szenarien blieb er unter der Sichtweite von 12 Metern.

## Prüfungen wiederholen

Godot 4.6.3 Standard, OpenGL Compatibility, Mesa llvmpipe. Die Vergleichsbilder haben 1024 × 576 Pixel. Die mobilen Bilder zeigen das Android-Grafikprofil unter Linux. Messungen zu Bildrate, Erwärmung und Laufzeit auf einem Android-Gerät stehen aus.

```bash
python3 scripts/prepare-godot-assets.py
godot --headless --path godot --import
godot --headless --path godot --script res://tests/wildlife_test.gd
godot --headless --path godot --script res://tests/wildlife_bench.gd
godot --path godot --fixed-fps 60 --resolution 1024x576 --script res://tests/wildlife_capture.gd
godot --path godot --fixed-fps 60 --resolution 1024x576 --script res://tests/wildlife_capture.gd -- --only=photomode
godot --path godot --fixed-fps 60 --resolution 1024x576 --script res://tests/wildlife_capture.gd -- --profile=1 --only=photomode,portrait --out="$PWD/build/wildlife-mobile"
```

Der automatisierte Test lädt alle 24 Welten und prüft unter anderem die Hautbindung der Fühler und Füße, das Fluchtverhalten, das Anhalten an Land, freie Flugbahnen, Kamerawechsel, die Lautstärke und die Rückkehr aus dem Bewegungsstopp. Die Bilder entstehen im grafischen Lauf. Ein fehlender Grafiktreiber führt dort zum Abbruch.

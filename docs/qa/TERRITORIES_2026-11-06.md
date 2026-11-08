# Territorien: eine Landschaft und eine interaktive visuelle Identität · 06.11.2026

Godot 4.6.3, GL Compatibility. Alle Bilder sind echte X11/OpenGL-Aufnahmen mit Mesa-Software-Rendering, 1280 × 720:
- `godot/tests/territory_capture.gd`: Landschaft, Grenzen, Ankunft, Identität und Karte,
- `godot/tests/emblem_capture.gd`: das Wappenblatt.

Es gibt keine Aufnahme von einem echten Gerät.

## Vorher

Die Regionen hingen über offene Grenzen zusammen, blieben aber einzelne Höhenfelder. Wer die Grenze überschritt, stand hinter einem Schleier am gegenüberliegenden Rand der neuen Region. Hinter dem Rand einer Region lag nur ihr eigenes Fernfeld, nie das Land des Nachbarn. Die Regionen unterschieden sich nur durch Namen und Farbe.

## Eine Landschaft je Schicht

[![Von Auralis über den Kamm nach Verdant, Sunscar und Tideglass; die Grenzmarke](territories-2026-11-06/landscape.jpg)](territories-2026-11-06/landscape.jpg)

`TerrainField.Continent` (`scripts/terrain_field.gd`) legt alle Regionen einer Schicht auf ihre Kontinentkacheln, 2,2 km voneinander entfernt (`connections.json`):
- **Ein durchgehender Boden.** Jede Kachel zeigt ihr eigenes Höhenfeld. Auf den letzten 100 m vor der Kachelkante gehen die Höhen beider Seiten weich ineinander über. Zwischen zwei Territorien liegt so ein durchgehender Grenzkamm.
- **Leere Kacheln** setzen die Umgebung des nächstgelegenen Territoriums fort.
- **Der erkundbare Kreis (1 km) bleibt unverändert.** Alle Punkte von Interesse, Lager und Wege bleiben, wo sie waren.
- **Nach einem Wechsel ist das Gelände identisch.** Gemessen über 40 Punkte im Grenzband war die größte Abweichung 2 · 10⁻¹³ m.
- **Jedes Territorium behält seinen Boden.** Gelände-Kacheln tragen die Palette ihres Territoriums: Textur, Tönung, Fels, Ufer und Schneegrenze (`terrain_stream.gd`). Wo eine Kachel über eine Grenze reicht, zeichnet der Shader den Anteil des Nachbarn mit dessen zweiter Palette (`terrain.gdshader`, `*_b`). Gras endet am Wüstenrand von Sunscar, Sand und Inseln beginnen in Tideglass.
- **Jedes Territorium behält sein Wasser.** Jedes Meer und jedes Lavafeld liegt auf seiner eigenen Höhe, als eigene Fläche über den Kacheln seines Territoriums, maskiert (`water.gdshader`). In Auralis sind das sieben Flächen: das eigene Wasser, die Meere von Verdant, Frostspire, Umbral, Tideglass und Fantasia und die Lava von Emberforge.
- **Die Flora** wächst nur im eigenen Territorium. Jenseits der Kante zeigt sich der Boden des Nachbarn, dessen Bäume erscheinen beim Betreten.
- **Erster Aufbau:** Auralis mit seinen acht Nachbarn braucht headless etwa 1 s, Verdant danach 1,5 s. Die Höhenfelder einer Schicht bleiben im Speicher, für die Oberwelt etwa 25 MB.

## Nahtlos über die Grenze

- Die Grenze liegt jetzt an der Kachelkante, 1,1 km vom Zentrum. Gemeint ist die Kante zum Nachbarn, der in dieser Richtung liegt.
- Zu ihm hin ist ein Korridor offen, das Viertel des Landes, das ihm zugewandt ist. In Richtungen ohne Nachbarn endet die Region weiter am Kreis.
- Beim Übertreten wird der Nachbar zum aktiven Territorium. Der Reisende steht auf **genau derselben Stelle**, nur der Ursprung rückt um eine Kachel weiter. Es gibt keinen Schleier und keinen Versatz mehr.
- Das gilt zu Fuß, im Auto, im Flugzeug und auf dem Drachen. Richtung, Tempo, Höhe und Kamera bleiben.
- Kurz vor der Kante nimmt die Luft die Nebelfarbe des Nachbarn an, an der Kante selbst halb und halb.
- Die Grenzsteine stehen am Pass. Das ist jetzt der Weg, dessen höchster Punkt bis zur Kachelkante am niedrigsten liegt.

## Interaktive visuelle Identität

[![Die 20 Wappen](territories-2026-11-06/emblems.jpg)](territories-2026-11-06/emblems.jpg)

`connections.json` hat einen neuen Block `territories`. Er gibt jedem der 20 Territorien:
- eine Schildform (Heater, Drachenschild, rund, Sechseck, Raute),
- ein Zeichen (Auge, Berg, Flamme, Welle, Baum, Mond, Sonne, Stern, Hyperwürfel, Atom, Spirale, Finsternis, Tor, Flügel, Heiligenschein, Hörner, Krone, Pilz, Planet, Klaue),
- drei Farben (Feld, Zeichen, Rand),
- einen Leitspruch und einen Beinamen.

`scripts/territory_emblem.gd` zeichnet daraus das Wappen. Dasselbe Wappen erscheint im HUD, auf der Karte, im Identitäts-Panel und auf den Bannern in der Welt.

[![Banner am Pass, Grenzmarke von der Verdant-Seite, Ankunftskarte, Karte mit Territorium](territories-2026-11-06/borders.jpg)](territories-2026-11-06/borders.jpg)

[![Banner der Territorien vor den Ankunftsgebäuden von Auralis und Sunscar](territories-2026-11-06/banners-camp.jpg)](territories-2026-11-06/banners-camp.jpg)

- **Banner** (`territories.gd`, `banner.gdshader`) aus Stoff, der im Wind weht. Die Bilder werden einmal gerendert und mit Mipmaps eingebacken.
  - Zwei Banner flankieren die Tür des Ankunftsgebäudes.
  - Am Pass hängen die Banner von hier und von drüben.
  - Auf dem Kamm an der Kachelkante steht eine Grenzmarke: ein Obelisk mit doppelseitigem Banner. Von jeder Seite zeigt er das Wappen des Landes vor einem, dazu „AURALIS BASIN ⇄ VERDANT CANOPY“.
- **Ankunftskarte** beim Betreten eines Territoriums mit Wappen, Name, Beiname, Leitspruch und Stand (Anker und Wächter). Dazu steht, wie man kam: „Über die Grenze aus Auralis Basin“ oder über welches Tor. Ein Tippen öffnet die Identität.
- **Wappen im HUD** vor dem Regionsnamen. Ein Tippen darauf oder die Taste I öffnet das Identitäts-Panel. (Zuerst lag es auf T, das schon „Waffe wechseln“ war; seit dem 07.11. ist es die eigene, umbelegbare Aktion „Identität“.)
- **Gesichert:** Wird ein Territorium gesichert, werden seine Banner golden, das Wappen bekommt einen goldenen Schein, und die Karte meldet „Territorium gesichert“.
- **Karte:**
  - Das Territorium ist als goldenes Quadrat eingezeichnet. Das Relief zeigt jenseits davon das Land der Nachbarn.
  - Der Kontinent erscheint als Raster aus Wappen. Ein Tippen auf ein Wappen öffnet dessen Identität.
  - Ist neben der Karte kein Platz, liegt das Raster kompakt in ihrer rechten oberen Ecke.

[![Identität von Verdant und die Ansicht der Fantasiewelt](territories-2026-11-06/identity.jpg)](territories-2026-11-06/identity.jpg)

**Identitäts-Panel:**
- Wappen groß, mit Beiname und Leitspruch.
- Die drei Farben mit Hex-Werten, Schildform und Zeichen.
- Lage auf dem Kontinent, Stand und alle Wege.
- Die Nachbarn als Wappen: Ein Tippen zeigt deren Identität, „Zurück“ kehrt heim.

## Prüfung

Der Smoke-Test (`--smoke-test`) prüft unter anderem:

**Landschaft und Übergang**
- Auralis liegt mit den acht anderen Oberwelt-Territorien in einer Landschaft.
- Jenseits des Westrands liegt Verdants eigener Boden.
- Eigenes Wasser je Territorium.
- Der Korridor zum Nachbarn ist offen; in Verdant endet das Land im Westen.
- Die Luft färbt sich an der Grenze.
- Zu Fuß über die Kachelkante: dieselbe Stelle, dieselbe Bodenhöhe (< 1 cm), jetzt in Verdant.
- Auto und Flugzeug fahren und fliegen weiter.

**Identität**
- Die Ankunftskarte nennt Territorium und Herkunft.
- Die Grenzmarke steht auf dem Kamm.
- Das HUD trägt das Wappen, und es gibt 20 Identitäten.
- I öffnet das Panel; ein Nachbarwappen zeigt dessen Identität; Schließen kehrt ins Spiel zurück.
- Sichern macht die Banner golden.
- Die Karte zeigt alle 20 Wappen, und ein Tippen öffnet die Identität.

## Grenzen der Umsetzung

- **Ein Territorium zur Zeit.** Gegner, Lager, Punkte von Interesse und Flora gibt es nur im aktiven Territorium. Jenseits der Kante sieht man das Land des Nachbarn, aber noch nicht seine Bewohner. Beim Übertreten wird die Region neu aufgebaut; auf dem Gerät ist das ein kurzer Ruckler, gemessen ist er nicht.
- **Schichten** bleiben über Tore verbunden: Oberwelt, Himmelsschicht, Dimensionen, Tiefe und Weltraum liegen nicht übereinander im Raum.
- **Nur Godot.** Unreal und Unity lesen `territories` und die Kontinentlandschaft nicht.

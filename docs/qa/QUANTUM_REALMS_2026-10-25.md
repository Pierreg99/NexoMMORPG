# Quantum Realms und Realm-Galerie · 25.10.2026

Die native Godot-Szene erhält sechs langsam bewegte, sechseckige Forschungsterrassen, zwei große Pylonen und zwei transparente Energiegitter. Diese Strukturen rahmen den vorhandenen Orbitalkern und verteilen sich über den Horizont. Hexagonale Sockel und violette Ringe machen die drei bestehenden Questanker erkennbar.

Der Detailpass ersetzt scharfkantige Modulklötze durch gefaste Gehäuse mit durchgehenden inneren Trägern. Dunkle Wartungspaneele besitzen fünf Lüftungsleisten und vier sechskantige Schraubenköpfe je Modul. Zwölf getrennte Deckplatten pro Terrasse haben modellierte Fugen und bleiben innerhalb des tragenden Hexagons. Gebürstete Legierung verwendet zwei vorhandene, selbst erzeugte 256-Pixel-Normal-/Rauheitskarten; fotografisches Riffelblech bleibt auf den Decks. Schmale seitliche Lichtleisten lassen die Paneele frei. Das sind zusätzliche Geometrie- und Materialdetails, keine fotorealistische Gesamtabnahme des Spiels.

Die schwebenden Bauten sind dekorative Landmarken außerhalb des begehbaren Bezirks. Gelände-Kollisionen, der 24-Meter-Bewegungsradius und die vorhandene Ankerkampagne bleiben erhalten. Es sind keine zusätzlichen erreichbaren Plattformlevel, Brücken oder Quests hinzugefügt. Die Darstellung gehört zum Godot-Client; die MJS-Version hat weiterhin acht Browserregionen, und die Unreal-Map muss separat im Editor aufgebaut werden.

## Tatsächliche Aufnahmen

![Quantum Realms · Cinematic](quantum-2026-10-25/quantum-cinematic.png)

Quantum Realms: aktuelle Godot/OpenGL-Aufnahme der neuen Architektur. Der [Renderer-Test](quantum-2026-10-25/visual.json) erfasst die drei Qualitätsprofile bei derselben Kamera.

![Quantum · tatsächliche Nahaufnahme der Gehäuse und Wartungspaneele](quantum-2026-10-25/quantum-closeup.png)

Die Nahaufnahme zeigt die tatsächlich gerenderten Kanten, Fugen, gebürsteten Flächen, Lüftungsleisten und Schraubenköpfe. Keine Konzeptgrafik.

![Hyper Dimension](quantum-2026-10-25/hyper-dimension.png)

![Devil Haze Sky](quantum-2026-10-25/devil-haze-sky.png)

Hyper Dimension und Devil Haze Sky: echte Aufnahmen aus der zuvor geprüften filmischen Kamera vom selben Tag. Diese beiden Szenen wurden durch den Quantum-Pass nicht verändert; ihre Bilder stammen aus dem vorherigen [Kamera-Prüfstand](CINEMATIC_CAMERA_2026-10-25.md). Keine Konzeptbilder oder Unreal-Aufnahmen.

## Grafikprofile und Prüfstand

Performance blendet beide transparenten Energiefelder sowie die 18 Gruppen mit Schrauben und Lüftungsleisten aus und behält die bestehenden Licht-/MSAA-Budgets. Gehäuse und Deckplatten bleiben erhalten. Balanced und Cinematic zeigen auch die feinen Anbauteile. Ein kleiner prozeduraler Shader erzeugt die Gitter; die beiden Legierungskarten sind kleine zusätzliche Dateien aus dem bestehenden Oberflächengenerator. Weniger Bewegung hält die Terrassen, Orbitalstrukturen und Feldphase still.

Der [echte X11/OpenGL-Test](quantum-2026-10-25/visual.json) besteht mit drei gerenderten Profilen, korrekter Feldsichtbarkeit, Bodenkontakt und 100 Leben im Lager. Die Quantum-Aufnahme bleibt bei Spielzeit 6 und 123 mit reduzierter Bewegung pixelgleich; für diesen Umgebungsvergleich sind Figurenanimationen pausiert. Mesa/llvmpipe ist Software-Rendering; Tablet-FPS, Temperatur und physische Bedienung sind damit nicht abgenommen. Die zwei bekannten Texturfreigabe-Warnungen von jeweils 87.380 Bytes beim Beenden bleiben offen.

Der [Laufzeittest](quantum-2026-10-25/runtime.json) besteht weiter mit zwölf Regionen, 42 Modellen, 135 Clips, Fähigkeiten, Items, Touch und Speicherfortsetzung. Die [Kampagne](quantum-2026-10-25/campaign.json) besteht mit zwölf tatsächlichen Abschlüssen und 600 Essenz; Positionen und Abklingzeiten sind dort geskriptet.

Die [aktualisierte signierte ARM64-Entwicklungs-APK](quantum-2026-10-25/android.json) umfasst **126.229.395 Bytes**. Alle 42 Modellressourcen, vier Kataloge, vier Shader und die beiden importierten Legierungstexturen sind geprüft; Signatur und 16-KiB-Archivausrichtung bestehen. SHA256: `f9482d239337af5aef3b77a576b7f50ea3bf0b1362db215357199c17cc499ba3`. Der bekannte Android-Vorlagenhinweis bleibt im Bericht. Datei: `build/android-godot/Nexo-arm64-debug.apk`.

Der GitHub-Dateiupload war zuletzt durch HTTP 401 blockiert, GitHub-CI durch Konto-Abrechnung. Die Prüfungen oben wurden lokal ausgeführt. [Quellstand und Belegprüfsummen](quantum-2026-10-25/provenance.json)

[Godot](../../godot/README.md) · [Android](../GODOT_ANDROID.md) · [Roadmap](../UNREAL_ROADMAP.md)

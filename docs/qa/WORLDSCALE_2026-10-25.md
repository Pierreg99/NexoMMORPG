# Worldscale · Vegetation, Set-Dressing, Gelände und Progression · 25.10.2026

Der Worldscale-Pass baut alle zwölf nativen Regionen grundlegend aus. Bisher standen auf kahlem Boden einige Felsen und in drei Biomen dünne Kreuzkarten-Bäume. Jetzt erhält jede Region ein eigenes Vegetations- und Set-Dressing-Kit aus **18 prozedural modellierten Geometriearten**. Insgesamt sind es **38.110 platzierte Objekte**. Lager, Anker, Portal und die Wege dorthin bleiben frei. Spielerisch kommen wilde Patrouillen, Erfahrungspunkte und 30 Stufen hinzu. Die Daten liegen in einer gemeinsamen Quelle für Godot, Unreal und einen neuen Unity-Client.

Dieser Pass ist eine weitere Entwicklungsstufe. Die Modelle sind stilisierte Low-Poly-Geometrie mit Vertexfarben. Das Produktionsniveau großer kommerzieller Titel ist damit nicht erreicht.

![Alle zwölf Regionen nach dem Pass, tatsächliche Godot-Aufnahmen](worldscale-2026-10-25/overview-after.jpg)

## Tatsächliche Vergleichsbilder

Godot 4.6.3, X11/OpenGL Compatibility, Mesa llvmpipe, Balanced. Kamera und Umgebungs-Spielzeit (4 s) sind vorher und nachher identisch. „Vorher“ stammt von `410ab2c`, dem Stand vor diesem Pass. Figurenanimationen laufen weiter; ihre Posen sind deshalb keine pixelgleichen Vergleichsbedingungen.

| Region | Vorher | Nachher |
|---|---|---|
| Auralis Basin | ![](worldscale-2026-10-25/auralis-vista-before.jpg) | ![](worldscale-2026-10-25/auralis-vista-after.jpg) |
| Verdant Canopy | ![](worldscale-2026-10-25/verdant-vista-before.jpg) | ![](worldscale-2026-10-25/verdant-vista-after.jpg) |
| Tideglass Isles | ![](worldscale-2026-10-25/tideglass-vista-before.jpg) | ![](worldscale-2026-10-25/tideglass-vista-after.jpg) |
| Frostspire Peaks | ![](worldscale-2026-10-25/frostspire-vista-before.jpg) | ![](worldscale-2026-10-25/frostspire-vista-after.jpg) |
| Umbral Mire | ![](worldscale-2026-10-25/umbral-vista-before.jpg) | ![](worldscale-2026-10-25/umbral-vista-after.jpg) |
| Sunscar Expanse | ![](worldscale-2026-10-25/sunscar-vista-before.jpg) | ![](worldscale-2026-10-25/sunscar-vista-after.jpg) |

Aus Spielerperspektive:

| Region | Vorher | Nachher |
|---|---|---|
| Verdant Canopy | ![](worldscale-2026-10-25/verdant-camp-before.jpg) | ![](worldscale-2026-10-25/verdant-camp-after.jpg) |
| Tideglass Isles | ![](worldscale-2026-10-25/tideglass-camp-before.jpg) | ![](worldscale-2026-10-25/tideglass-camp-after.jpg) |

Weitere Paare: [Emberforge](worldscale-2026-10-25/emberforge-vista-after.jpg) · [Celestial](worldscale-2026-10-25/celestial-vista-after.jpg) · [Hyper Dimension](worldscale-2026-10-25/hyper-dimension-vista-after.jpg) · [Quantum Realms](worldscale-2026-10-25/quantum-realms-vista-after.jpg) · [Devil Haze Sky](worldscale-2026-10-25/devil-haze-sky-vista-after.jpg) · [Endworld](worldscale-2026-10-25/endworld-vista-after.jpg) · [Lageransichten Sunscar/Frostspire](worldscale-2026-10-25/frostspire-camp-after.jpg). Zu jedem Bild liegt die `-before.jpg` daneben.

## Was sich geändert hat

**18 Geometriearten.** Gras, Farn, Blumen, Büsche, Laubbäume, Nadelbäume (in Frostspire mit Schneekappen), tote Bäume, Palmen, gerippte Kakteen, Schilf mit Rohrkolben, Pilzgruppen (in Umbral leuchtend), Kristallcluster, Obsidian-Dornen, Basaltsäulen, liegende Stämme mit Moos, Korallen, Kiesel und Findlinge. Alles ist echte Geometrie mit eingebackenen Vertexfarben und Verschattung. Jede Art hat zwei bis drei Varianten. Es werden keine neuen Texturen benötigt; Rinde verwendet in Godot die vorhandene Fotorinde.

**Zwölf Regions-Kits.** Auralis wird zur Blumenwiese mit Laubbäumen, Verdant zum dichten Nadelwald mit Farnen und Pilzen. Tideglass erhält Palmen, Dünengras und Korallen unter Wasser, Frostspire verschneite Tannen und Eiskristalle. Umbral zeigt tote Bäume, Schilf und leuchtende Pilze, Sunscar Kakteen und Sandsteinsäulen. Emberforge und Devil Haze Sky bekommen Basalt, glühende Dornen und verkohlte Bäume, die Dimensionsebenen Kristallfelder in ihrer Akzentfarbe.

**Spielbarkeit bleibt erhalten.** Lager, Anker, Portal, Drache, Reittier und Patrouillenreviere haben feste Freiflächen. Vom Lager zu jedem Anker und zum Portal führen Pfade: Bäume halten 2,6 m Abstand, Gras lässt eine 0,8 m breite Spur frei. Landmarken-Bezirke, Lavabecken und die Wasserlinie werden beachtet. Korallen stehen nur unter Wasser, Schilf am Ufer, alles andere auf trockenem Land. Stämme, Kakteen, Säulen, Dornen und Findlinge im spielbaren Bereich haben echte Kollision. Die Kamera kollidiert damit nicht; die Figur und Gegner schon.

**Technik.** Gestreut wird mit gechunkten MultiMeshes (32-m-Raster) und Sichtweiten je Profil. Ein neuer Wind-Shader bewegt die Pflanzen höhengewichtet; reduzierte Bewegung friert ihn ein. Das Gelände ist jetzt ein indiziertes 128×128-Raster statt 64×64, also mit vierfacher Dreieckszahl und geteilten Vertices. Steile Hänge zeigen Fels in Achsprojektion, flache Bereiche fleckige Moos-/Trockengras-/Frosttöne. Ufer in Tideglass und Umbral bekommen einen nassen, dunkleren und glatteren Streifen.

**Ein Rendering-Fehler wurde gefunden und behoben.** Im Compatibility-Renderer multipliziert Godot die MultiMesh-Instanzfarbe in die Vertexfarbe. Ohne gesetzte Instanzfarben war die gesamte Vegetation schwarz. Außerdem verlangt Godot im Uhrzeigersinn gewundene Vorderseiten. Jedes Dreieck wird jetzt passend zu seiner modellierten Normale gewunden.

## Budgets je Region

| Region | Objekte | sichtbar P / B / C | Dreiecke P / B / C | Hindernisse | Patrouillen | Arten |
|---|---:|---:|---:|---:|---:|---:|
| Auralis Basin | 6.782 | 1.830 / 4.182 / 6.782 | 250k / 496k / 763k | 6 | 3 | 8 |
| Frostspire Peaks | 2.194 | 701 / 1.419 / 2.194 | 88k / 155k / 228k | 10 | 3 | 6 |
| Emberforge Range | 1.758 | 566 / 1.142 / 1.758 | 69k / 116k / 166k | 12 | 3 | 7 |
| Tideglass Isles | 3.334 | 943 / 2.092 / 3.334 | 204k / 388k / 573k | 22 | 3 | 7 |
| Verdant Canopy | 5.488 | 1.576 / 3.439 / 5.488 | 194k / 355k / 529k | 14 | 4 | 9 |
| Umbral Mire | 3.992 | 1.123 / 2.491 / 3.992 | 157k / 315k / 485k | 8 | 4 | 8 |
| Sunscar Expanse | 2.224 | 677 / 1.420 / 2.224 | 111k / 194k / 284k | 9 | 4 | 7 |
| Celestial Reaches | 4.064 | 1.160 / 2.541 / 4.064 | 157k / 291k / 439k | 7 | 4 | 7 |
| Hyper Dimension | 2.014 | 629 / 1.302 / 2.014 | 65k / 129k / 196k | 13 | 5 | 5 |
| Quantum Realms | 2.056 | 611 / 1.315 / 2.056 | 67k / 132k / 199k | 7 | 5 | 5 |
| Devil Haze Sky | 1.930 | 604 / 1.245 / 1.930 | 70k / 121k / 175k | 7 | 5 | 6 |
| Endworld | 2.274 | 725 / 1.473 / 2.274 | 78k / 145k / 215k | 14 | 5 | 6 |

P / B / C = Performance / Balanced / Cinematic. Die Dreieckszahlen sind eine **Obergrenze vor dem Distanz-Culling**. Gras ist in Performance nur bis 30 m sichtbar, in Balanced bis 48 m und in Cinematic bis 72 m. Kollidierende Objekte sind in allen Profilen gleich, damit nichts Unsichtbares im Weg steht. Ein Regionsaufbau dauerte im Headless-Test 315–472 ms. Das sind Software-Messungen, keine Tablet-Bildraten.

## Progression

- **Wilde Patrouillen:** drei bis fünf je Region, abseits von Lager und Ankern (mindestens 11 m). Je nach Biom sind es Splitterlinge, Gezeitenläufer oder Glutläufer. Sie streifen umher, greifen innerhalb von 7 m an, kehren nach 14 m zurück und erscheinen nach 45 s wieder. Leben und Schaden steigen mit der Region.
- **Erfahrung und Stufen:** Patrouillen geben 20–86 EP, Ankerwächter 60, der Nexus-Wächter 250. Patrouillen geben **keine Items und keine Essenz**; Kampagnenbelohnungen bleiben einmalig. 30 Stufen; jede bringt +8 Leben und +4 % Fähigkeitsschaden. Ein Stufenaufstieg füllt das Leben.
- **Ambiente:** Fünf Tiere ziehen pro Region Kreise im Außenbereich, drei Vögel kreisen über dem Gebiet. Reduzierte Bewegung hält sie an.
- **Speicherstand:** Das Feld `xp` ergänzt das bestehende v1-Format. Ältere Spielstände laden auf Stufe 1.

## Prüfstand

| Prüfung | Ergebnis |
|---|---|
| [Worldscale-Engine-Test](worldscale-2026-10-25/worldscale-test.json) | **bestanden**, 12 Regionen, 0 Fehler |
| Regeln (`rules_test.gd`) | bestanden: 2.167 Geländepunkte und die 30-Stufen-Kurve |
| [Laufzeit-Smoke](worldscale-2026-10-25/runtime.json) | bestanden: 46 Modelle, 145 Clips, zwölf Regionen mit Bodenkontakt |
| [Kampagne](worldscale-2026-10-25/campaign.json) | bestanden: zwölf Regionen, genau 600 Essenz, 91 Fähigkeitseinsätze (vorher 93, Stufenschaden) |
| [Grafikprofile](worldscale-2026-10-25/graphics.json) | bestanden: 36 Regions-/Profilkombinationen, pixelgleiche Küste bei reduzierter Bewegung, jetzt einschließlich Wind und Tieren |
| Quantum-, Infernal-, Overdrive- und Kino-Aufnahmen | bestanden |
| [Unreal-portable Prüfungen](worldscale-2026-10-25/unreal-verification.json) | bestanden: Regeln, Flora-Geometrie, Daten. Kein Unreal-Build |

Der Worldscale-Test baut jede Region tatsächlich auf. Er prüft die Mindestmenge und Artenvielfalt sowie Kollision im spielbaren Bereich. Für jedes der 38.110 Objekte werden die Freiflächen und Pfade nachgerechnet. Die Dichte muss mit dem Profil steigen, Hindernisse müssen in jedem Profil sichtbar sein, und der Wind folgt der reduzierten Bewegung. Pro Region gilt außerdem ein Dreiecksbudget. **Eine echte `CharacterBody3D` läuft physikalisch vom Lager zu allen drei Ankern und zum Portal, in allen zwölf Regionen.** Geprüft werden außerdem Patrouillenschaden, die genaue EP-Belohnung und das Ausbleiben von Items und Essenz. Weitere Fälle sind der Respawn, der Stufenaufstieg mit vollem Leben, Speichern und Laden der EP sowie ein alter Spielstand ohne EP. Die Godot-Kurve wird zudem mit der gemeinsamen Datei verglichen.

Grenzen: Mesa/llvmpipe ist Software-Rendering. Beim Beenden bleiben die bekannten zwei Texturfreigabe-Warnungen zu je 87.380 Bytes. Echte Tablet-Bildraten, Temperatur und eine manuelle Spielrunde sind nicht bestätigt.

**Android:** Die [neue signierte ARM64-Entwicklungs-APK](worldscale-2026-10-25/android.json) enthält diesen Pass (Quellstand `57924ab`). Sie umfasst **126.902.282 Bytes**; SHA256 `935cce38192dbc5cc2c23a885f227ff4040105b12f658cd5848f0cc7c69974c0`. Der Export prüft die Signatur, die 16-KiB-Ausrichtung, alle 46 Modellressourcen, sechs Shader einschließlich `foliage.gdshader` und die Katalogdateien einschließlich `Data/worldscale.json`. Datei: `build/android-godot/Nexo-arm64-debug.apk`. Die bekannte Vorlagenwarnung zum Themed-Icon bleibt. Installation und Spielbetrieb auf dem Xiaomi Pad 7 sind nicht bestätigt; ein öffentlicher Download wird weiterhin nicht angeboten.

## Gemeinsame Daten und Unreal

`unreal/Content/Data/worldscale.json` ist die gemeinsame Quelle. Sie enthält Kits, Profildichten, Sichtweiten, Kollisionsmaße, Freiflächen, Pfade, Landmarken-Bezirke, Wasserlinien, das Patrouillenlayout und die EP-Konstanten. Godot liest die Datei über `prepare-godot-assets.py`. Unreal liest sie direkt.

Für Unreal liegen die 18 Geometriearten und der Streualgorithmus als engine-unabhängiges C++17 in [`NexoFlora.h`](../../unreal/Source/NexoMMORPG/Public/NexoFlora.h). Sie werden wie `NexoRules.h` mit g++/clang++ (`-Wall -Wextra -Werror -Wshadow`) kompiliert und getestet. Geprüft werden alle Arten, Determinismus, Windung gegen Normale, Budgets, Freiflächen, Pfade, Wasserbänder und Profildichte. `NexoRules.h` erhält dieselbe Stufenkurve.

Der Unreal-Adapter (`NexoWorldscale.cpp`) baut zur Laufzeit `UStaticMesh`es aus `FMeshDescription`s. Die Instanzen liegen in profilgruppierten HISM-Komponenten. Server und Clients erzeugen dieselben Hindernisse. Patrouillen, EP im `PlayerState`, levelabhängiges Leben und Schaden, HUD und Offline-Speicher sind ergänzt. Die Import-Pipeline erzeugt das Material `M_NexoFlora` mit Vertexfarbe und Wind.

**Dieser Unreal-Code wurde nicht kompiliert und nicht im Editor ausgeführt.** In der Arbeitsumgebung gibt es keine Unreal Engine. UHT, der Modul-Build, der Laufzeit-Meshbau und das Materialskript sind deshalb offen. Ob die Windungskonvention in Unreal korrekt ist, muss eine Editor-Aufnahme zeigen. Die Konvention folgt dem vorhandenen Gelände- und Ringcode des Projekts.

**Weitere Unreal-Erweiterung:** `NexoRules::Layers` berechnet Felsanteil, nasse Uferzonen und eine Fleckenmaske, dieselben Bodenschichten wie die Godot- und Unity-Shader. Das prozedurale Gelände speichert sie als Vertexfarben für das neue `M_NexoTerrain`. Infernalische Regionen verwenden Sentinel-Wächter und den Abyssal Archon wie in Godot. Fünf Tiere und drei Vögel ziehen pro Region umher. Die Gewichte sind portabel getestet; auch dieser Teil ist nicht kompiliert.

## Unity

Bisher gab es keine Unity-Variante. Neu ist [`unity/`](../../unity/README.md), ein Unity-6-Client auf denselben Daten: zwölf Regionen, Worldscale-Flora, Kampagne, Fähigkeiten, Patrouillen, Stufen, Grafikprofile, Touch und das Godot-v1-Speicherformat. Die 46 GLBs werden zur Laufzeit mit glTFast geladen.

Ein Unity-Editor stand nicht zur Verfügung. Geprüft wurde deshalb, was ohne Editor geht ([Bericht](worldscale-2026-10-25/unity-verification.json), [Kern](worldscale-2026-10-25/unity-core.json)):

- Der engine-unabhängige C#-Kern läuft mit .NET 8 (C# 9 wie Unity 6). Er bildet **alle 143.466 Vertices** von 138 Flora-Modellvarianten, 2.772 Geländehöhen und 900 Streuinstanzen exakt wie das native C++ ab (Toleranz 1e-9).
- Alle zwölf Worldscale-Layouts entstehen mit 38.110 Objekten, freien Zielbereichen und Hindernissen. Eine komplette 12-Regionen-Kampagne ergibt genau 600 Essenz. Einmalige Belohnungen, Speichern und Laden sowie die Migration alter Spielstände sind geprüft; insgesamt sind es 3.438 Prüfungen.
- Die gesamte Unity-Laufzeitschicht kompiliert gegen die UnityEngine-Referenzassemblies, mit und ohne Input System. glTFast und Input System sind dabei durch Signatur-Stubs ersetzt. Eine absichtlich falsche API-Nutzung wurde als Gegenprobe abgelehnt.

Beim Portieren fiel ein echter Fehler im C++-Kern auf. `Grass()` und `DeadTree()` riefen mehrere Zufallswerte innerhalb einer Argumentliste ab. C++ legt deren Auswertungsreihenfolge nicht fest, sodass verschiedene Compiler, etwa für Server und Client, andere Pflanzen hätten erzeugen können. Jeder Zufallswert wird jetzt in einer eigenen Anweisung gezogen.

**Nicht abgedeckt:** Unity-Import, Shaderkompilierung, Editor-Skript, Spielbetrieb, Rendering und eine Unity-APK.

[Quellstand und Prüfsummen](worldscale-2026-10-25/provenance.json) · [Godot](../../godot/README.md) · [Unreal](../../unreal/README.md) · [Roadmap](../UNREAL_ROADMAP.md)

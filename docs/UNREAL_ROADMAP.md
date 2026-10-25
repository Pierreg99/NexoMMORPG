# NEXO · Unreal-Roadmap

Stand: 25.10.2026. Ziel ist ein natives **Unreal-Engine-5.6-Projekt** mit zwölf Regionen, animierten Schauplätzen, Charaktersteuerung, Menüs, Fähigkeiten, Items und einer Kampagnenfolge. Online beginnt mit einem autoritativen Listen-/Dedicated-Server-Prototyp über LAN oder direkte IP.

Die Wochen sind **Arbeitsziele, keine Liefergarantie**. Ein funktionsfähiger Unreal-Editor samt C++-Toolchain und Geräte-/Mehrclient-Zugriff ist Voraussetzung für die Engine-Abnahmen. Ohne diese Umgebung können Quellcode, Daten und portable Regeln vorbereitet und geprüft werden; ein Unreal-Build oder spielbarer Online-Stand folgt daraus nicht.

## Ausgangspunkt

| Bereich | Vorhandener Stand | Noch zu belegen |
|---|---|---|
| Bestehender Browser-Prototyp | Acht Szenen, vier Avatar-Modelle und 46 Katalog-/Pilotmodelle; lokale Quest, Speicher und Touch wurden separat geprüft | Diese Browser-Ergebnisse gelten nicht als Unreal-Abnahme |
| Unreal-Grundlage | Projekt-/Target-Konfiguration und native C++-Quellen für Charakter, Terrain, UMG, Touch, Wächter, Kampagne und Server-RPCs; portable Spielregeln geprüft | UHT, Unreal-C++-Build und Start im Editor |
| Asset-Portierung | 46 Mesh-FBXs und 145 Animations-FBXs exportiert; die frühere Rückimportstichprobe mit vier Modellen und 13 Clips deckt die vier neuen Quellen noch nicht ab | Alle Modelle, Materialien und Clips im Unreal-Editor importieren und visuell prüfen |
| Welt- und Fähigkeitsdaten | Zwölf Regionsdefinitionen und neun Fähigkeitsdefinitionen | Native Szenen, Effekte, Kollisionen und tatsächliche Spielinteraktionen |
| Skins | 100 Full-/Mini-Konzeptpaare; 100 Farbpaletten für bestehende Scout-Meshes vorbereitet | Individuelle 3D-Outfits sind ein eigener Produktionsauftrag; Paletten ersetzen sie nicht |
| Online | Quellen für Serverentscheidungen über Schaden, Questfortschritt, Inventar und Belohnungen; Listen-/Direkt-IP-Verbindung und Server-Target vorbereitet | Mehrclient-Läufe, Netzfehler, Dedicated Server und persistente Spieleridentitäten |
| Xiaomi Pad 7 | Android-ARM64-Konfiguration, konservatives Grafikprofil und APK-Packaging-Befehl vorbereitet | Engine-/Android-Toolchain, tatsächliche APK, Installation und physischer Tablet-Test |

Die vier neuen Regionen heißen **Hyper Dimension**, **Quantum Realms**, **Devil Haze Sky** und **Endworld**. Endworld ist ein zusätzliches Endgame-Gebiet. Die bisherigen acht Regionen bleiben Teil des Datenbestands.

## Zusätzliche Clients vom 24.10.2026

Die [Godot-Version](../godot/README.md) nutzt dieselben Modell- und Weltquellen und ergänzt einen nativen Android-ARM64-Client. Tatsächliche Godot-Engineprüfungen decken zwölf Szenen, 46 importierte Modelle, 145 Animationsclips, Fähigkeiten, Items, Touch-Routing und lokale Speicherfortsetzung ab. Die [Android-Anleitung](GODOT_ANDROID.md) beschreibt den getrennten APK-Export und die weiter offene physische Tablet-Abnahme. Diese Ergebnisse bestätigen keinen Unreal-Build und keinen Online-MMORPG-Betrieb.

Die [MJS-Distribution](WEB_DEPLOY.md) verpackt den vorhandenen Browserclient in `play` mit 25 Modellquellen beziehungsweise `full` mit allen 46 Viewer-Modellen. Beide enthalten acht Browser-Regionen. Der Pages-Workflow lädt nur die gebaute Laufzeitdistribution hoch. Der gebaute Browserstand wurde einschließlich Touch, Quest, Save-Reload und Hosting-Unterpfad geprüft.

Die Godot-Kampagne hat inzwischen ein Journal mit zwölf Regionsständen und konkreter Zielhilfe. Ein vollständiger Engine-Test schließt über tatsächliche Kampf-/Interaktionsmethoden alle zwölf Regionen einschließlich Endworld mit 600 Essenz ab; Neustarts und doppelte Belohnungen sind geprüft. Positionen und Abklingzeiten werden im Test gezielt gesetzt. [Kampagnen-Prüfstand](qa/GODOT_CAMPAIGN_2026-10-24.md)

Der zusätzliche [Godot-Grafikpass](qa/GODOT_GRAPHICS_2026-10-24.md) stimmt Licht, Energieflächen, Himmel, Boden und Wasser/Lava ab. Tatsächliches OpenGL-Rendering deckt alle zwölf Regionen in drei Qualitätsstufen ab; die reduzierte Bewegung friert auch Wasser/Lava ein. Diese Godot-Nachweise ersetzen keine Unreal- oder Tablet-Abnahme.

Der folgende [Charakter-/Tierpass](qa/CHARACTERS_ANIMALS_2026-10-24.md) aktualisiert alle 24 Figuren-/Kreaturen-/Reittier-/Tiermodelle mit Geometrie und Oberflächen. Die 129 betroffenen Animationsclips behalten ihre Zeit-/Bewegungsdaten. GLBs und die tatsächlichen FBX-Quellen sind neu exportiert; Godot und MJS sind erneut geprüft. Der Unreal-Import benötigt weiterhin den Editor.

[Precision Overdrive](qa/PRECISION_OVERDRIVE_2026-10-24.md) verfeinert anschließend 13 Modellquellen mit technischer Rüstung und Resonanzmodulen. Die drei detaillierten Avatare benötigen je 21.240 statt 41.044 Dreiecke. Gemeinsame GLBs und vorbereitete FBXs werden aktualisiert; bestehende Unreal-/Geräte-Gates bleiben offen.

Für diese zusätzlichen Clients folgen als nächste Abnahmen Installation auf dem Xiaomi Pad 7, eine vollständige manuelle Kampagnenrunde, längere Grafik-/Temperaturmessungen und tatsächlich ausgeführte Hosting-/CI-Läufe. Die folgenden sechs Wochenziele bleiben ausdrücklich auf die Unreal-Migration bezogen.

## Wochenziele und Abnahmen

Der [native Licht-/Oberflächenpass](qa/STYLIZED_REALISM_2026-10-25.md) ergänzt Wolkenhimmel, kohärente PBR-Bodenmischung und kontrollierte Lichtkanten. Alle 36 Regions-/Profilkombinationen sind lokal gerendert. Als weitere Art-Aufgaben bleiben Gesichts-/Augengeometrie, Haare, Vegetationsvariation und dichteres individuelles Set-Dressing. Eine Qualitätsgleichheit mit Genshin Impact sowie die Übertragung dieser Godot-Shader nach Unreal sind nicht abgenommen.

[Precision Overdrive für alle Spezies und Klassenstile](qa/OVERDRIVE_SPECIES_CLASSES_2026-10-25.md) erweitert alle 26 vorhandenen Figuren-/Kreaturen-/Tierquellen und erhält 139 betroffene Animationsclips bytegenau. Die zehn auswählbaren Rollen-Kits und ihre Speicherfortsetzung sind im Godot-Client mit allen vier Avataren geprüft. Ihre prozedurale Umsetzung gehört bisher zu Godot; native Unreal-Klassenmodule, Kampfklassen und einzeln modellierte Outfits bleiben eigene Aufgaben. Die 26 aktualisierten FBX-Quellen sind lokal neu exportiert.

Der [infernalische Detailpass vom 25.10.](qa/INFERNAL_REALMS_2026-10-25.md) ergänzt gemauerte Architektur in fünf Godot-Ebenen, zwei animierte Dämonen und zwei Waffen mit tatsächlicher Beute-/Inventar- und Handbefestigung. Die gemeinsamen GLBs und vier zusätzlichen FBX-Quellen sind vorbereitet. Native Unreal-Platzierung, Importabnahme und ein neues Waffen-Nahkampfsystem sind weitere Aufgaben.

Godot Quantum Realms erhält am 25.10. eine [neue visuelle Raumstruktur](qa/QUANTUM_REALMS_2026-10-25.md) mit schwebenden Terrassen, Pylonen und Energiefeldern. Tatsächliche Renderer-Aufnahmen decken alle drei Profile und reduzierte Bewegung ab. Die schwebende Architektur bleibt Kulisse; begehbare Erweiterungen und neue Quests sind weitere Arbeitspakete. Diese native Godot-Gestaltung ist noch keine Unreal-Map.

Der anschließende Detailpass ergänzt gefaste Gehäuse, durchgehende Träger, Wartungspaneele, Lüftungsleisten, Sechskantschrauben und getrennte Deckplatten. Die Nahaufnahme dokumentiert diese Geometrie und ihre Legierungsmaterialien. Weitere Regionen und Figuren brauchen eigene Material-, Proportions- und Nahaufnahmeprüfungen; sie sind durch diesen Quantum-Pass nicht pauschal abgenommen.

Zusätzlicher Godot-Stand vom 25.10.: [Filmischer Fotomodus](qa/CINEMATIC_CAMERA_2026-10-25.md) mit drei Bildaufbauten, Kamerafahrt, Animationsvorschau und tatsächlichem PNG-Export. Als weitere filmische Arbeit folgen Übergänge zwischen Bewegungs-/Kampfanimationen, detaillierteres Set-Dressing der Regionen und geplante Szenenabläufe. Diese Punkte bleiben offen; die vorhandenen Kamerafunktionen belegen noch keinen vollständig filmisch produzierten Asset- und Animationsbestand.

Der [Worldscale-Pass vom 25.10.](qa/WORLDSCALE_2026-10-25.md) füllt alle zwölf Godot-Regionen mit 18 prozedural modellierten Vegetations- und Set-Dressing-Arten, insgesamt 38.110 Objekte. Dazu kommen ein viermal feineres Gelände mit Felshängen, wilde Patrouillen und 30 Stufen. Eine echte Spielfigur erreicht im Test in allen Regionen alle Ziele zu Fuß. Die Daten liegen gemeinsam in `unreal/Content/Data/worldscale.json`. Die Unreal-Seite ist vorbereitet: portable Geometrie und Streuung sind getestet, die Engine-Anbindung über Laufzeit-Meshes, HISM, Patrouillen und Erfahrung ist geschrieben. **Sie ist nicht kompiliert und gehört in die Abnahme von Woche 1–2.** Dazu kommen Bodenschichten über Vertexfarben (`M_NexoTerrain`), infernalische Wächtermodelle und umherziehende Tiere.

Neu ist außerdem ein [Unity-6-Client](../unity/README.md) auf denselben Daten. Sein C#-Kern bildet die Flora-Geometrie vertexgenau wie `NexoFlora.h` ab und besteht eine komplette Kampagnenprüfung; die Unity-Schicht ist gegen die UnityEngine-API typgeprüft. Editor-, Render- und Gerätelauf sind offen.

| Woche | Zeitraum | Konkretes Ergebnis | Abnahme und Abhängigkeiten |
|---|---|---|---|
| 1 | 26.10.–01.11.2026 | Reproduzierbarer Unreal-Projektstart; Asset-Vorbereitung, Materialien, Rigs und Clips importieren; zwölf Maps erzeugen | Unreal 5.6 samt C++-Toolchain verfügbar; Editor-Target kompiliert; Importbericht nennt alle 42 Modelle und erwarteten Clips; Start ohne Import-/Shaderfehler |
| 2 | 02.11.–08.11.2026 | Hyper Dimension, Quantum Realms, Devil Haze Sky und Endworld als unterschiedliche native Szenen; Gelände, animierte Landmarken und Qualitätsprofile | Figur bewegt sich auf sichtbarem Terrain; Kollisionen und Gebietsgrenzen funktionieren; Effekte und reduzierte Bewegung im Editor prüfen; echte Engine-Aufnahmen erstellen |
| 3 | 09.11.–15.11.2026 | Avatar-/Farbvariantenauswahl, Menüs, Tastatur, Gamepad und Touch; neun Fähigkeiten mit tatsächlichen Effekten und Abklingzeiten | Alle angebotenen Optionen funktionieren; Full/Mini korrekt skaliert; Cooldowns serverseitig geprüft; Touch nicht durch HUD verdeckt; 100 Paletten ausdrücklich als Farbvarianten beschriftet |
| 4 | 16.11.–22.11.2026 | Items, Loot, Ausrüsten, Quests und Kampagnenfortschritt; Endworld-Freischaltung und Abschluss | Vollständiger Ablauf vom ersten Ziel bis zur Endworld; Belohnung einmalig; ungültige Distanz, doppelte Interaktion und unberechtigte Items werden abgelehnt; Reload-/Save-Prüfung |
| 5 | 23.11.–29.11.2026 | LAN-/IP-Mehrspieler mit Listen Server und Dedicated-Server-Ziel; replizierte Spielfiguren, Quests, Schaden und Inventar | Mindestens zwei reale Clients; Serverautorität prüfen; Join/Leave/Reconnect und Mapwechsel; keine Belohnungsduplikate; Latenz/Paketverlust prüfen; Server-Build benötigt passende Engine-Distribution |
| 6 | 30.11.–06.12.2026 | Windows-/Linux-Entwicklungsbuilds und Android-ARM64-APK für Xiaomi Pad 7; Integrationskorrekturen, Grafik- und Geräteabnahme | Start außerhalb des Editors; alle zwölf Regionen auf Zielhardware prüfen; Grafikprofile und thermisches Verhalten messen; gleichzeitige Touch-Eingaben auf dem Tablet; Abschlussbericht mit Fehlern und reproduzierbaren Testbefehlen |

Wenn ein Gate blockiert ist, bleibt es offen. Unabhängige Arbeit kann vorgezogen werden; eine neue Kalenderwoche setzt keine Prüfung automatisch auf „bestanden“.

## Jede Änderung prüfbar halten

- Zusammenhängende, prüfbare Änderungen separat committen und pushen. Ein Grundlagen-Commit wird nicht als fertige Welt bezeichnet.
- README-Status aus den vorhandenen Daten aktualisieren; echte Modellzahlen, Farbpaletten und Konzeptzeichnungen getrennt zählen.
- Portable C++- und Datenprüfungen beim jeweiligen Zwischenstand ausführen. Sie ersetzen weder den Unreal-Compiler noch einen Editor-Lauf.
- Unreal-Import-, Build-, Szenen-, Mehrclient- und Gerätebelege mit Versions-/Quellstand ablegen. Neue Szenenbilder müssen aus dem tatsächlichen Unreal-Lauf stammen.
- Fehler und Blocker im Wochenbericht erfassen, statt fehlende Prüfungen als Erfolg zu behandeln.

## Wöchentlicher Stand

Der [Wochenlauf](../.github/workflows/weekly-status.yml) ist für **Montag, 08:00 UTC**, sowie manuelle Ausführung definiert. Er aktualisiert den erzeugten README-Status, prüft portable Regeln und Daten und veröffentlicht einen Bericht über einen Pull Request. Nach bestandenen Prüfungen versucht er ausschließlich diese erzeugten Berichts-/README-Änderungen automatisch zu mergen; fehlgeschlagene Berichte bleiben offen. Er veröffentlicht keinen Spielbuild und führt ohne Engine-Prüfstand keine Unreal- oder Mehrclient-Tests aus.

Zeitpläne laufen erst, wenn der Workflow im Standardbranch liegt und GitHub Actions samt Konto-/Berechtigungseinstellungen verfügbar ist. Frühere Läufe des Projekts waren wegen Abrechnung/Ausgabenlimit blockiert; die Workflow-Datei allein ist kein Nachweis eines aktiven Zeitplans.

[Berichte und Format](status/README.md) · [Unreal-Projekt](../unreal/README.md) · [Browser-Grafiknachweise](qa/PHYSICAL_ASSETS_2026-10-23.md)

## Nach dem Mehrspieler-Prototyp

Ein vollständiger öffentlicher MMORPG-Betrieb benötigt zusätzliche Arbeit: Authentifizierung, stabile Spieleridentitäten, Datenbank und Migrationen, autoritative Persistenz, Matchmaking bzw. Weltzuweisung, Last-/Stresstests, Betrieb und Monitoring sowie Missbrauchsschutz. Diese Dienste sind durch einen Listen Server oder eine direkte IP-Verbindung nicht automatisch vorhanden.

Ebenso benötigen 200 individuell modellierte Full-/Mini-Outfits eigene Geometrie, Rig-/Gewichtsarbeit, LODs, Animationstests und Art-Abnahmen. Dafür wird nach der Asset-Portierung ein gesonderter Produktionsplan mit belastbaren Kapazitäten erstellt.

# NEXO · Unreal Engine 5.6

Native C++-Migration des vorhandenen Browser-Prototyps. Die Quellen enthalten Weltaufbau, Spielfiguren, Fähigkeiten, Kampagnenfortschritt, UMG-Menüs, Touch-Eingaben und einen Listen-/Direkt-IP-Mehrspieleransatz. **Ein Unreal-Build und ein Lauf im Editor sind noch nicht nachgewiesen:** In der Entwicklungsumgebung fehlt die Engine. [Prüfstand und offene Abnahmen](../docs/qa/UNREAL_MIGRATION.md)

## Umfang dieses Zwischenstands

| Bestandteil | Vorbereitet in den Quellen |
|---|---|
| Welten | 12 Definitionen; Importskript erzeugt Karten, C++ erzeugt Terrain und animierte Wahrzeichen zur Laufzeit |
| Modelle | Import von 42 vorhandenen GLBs mit Materialien und separaten Animationsclips |
| Spieler | 4 Modellvarianten; 100 Farbpresets auf vorhandener Geometrie |
| Fähigkeiten | 9 Definitionen mit serverseitigen Abklingzeiten und Effekten |
| Kampagne | Drei bewachte Resonanzanker und einmalige Gebietsbelohnung; zusätzliche Endworld-Freischaltung |
| Items | 11 Typen; Inventar, Ausrüsten sowie Heilung durch Nahrung und Tränke |
| Bedienung | Tastatur/Maus, Gamepad-Eingaben, UMG-Menüs und Bildschirmtasten mit Kamera-Touch |
| Grafik | Drei Profile und reduzierte Umgebungsbewegung; PC-Profil mit Lumen-Konfiguration |
| Netzwerk | Listen-Host, Direkt-IP, replizierter Spielerzustand und Server-Target; tatsächlicher Mehrclient-Test offen |
| Unity-Schwesterclient | `unity/` nutzt dieselben Daten, dieselbe Flora-Geometrie (C#-Port, vertexgenau gegen `NexoFlora.h` geprüft) und dieselben Zufallsströme |
| Worldscale | 18 Flora-/Set-Dressing-Arten aus `worldscale.json`, Laufzeit-Meshes in profilgruppierten HISM-Komponenten, serverseitige Hindernisse, wilde Patrouillen, 30 Stufen mit Erfahrung im `PlayerState`; nicht kompiliert |

Die 100 Full- und 100 Mini-Zeichnungen im ursprünglichen Skin-Katalog bleiben **2D-Konzepte**. Die Farbpresets sind keine 200 neu modellierten Outfits. Die vorhandenen Modelle sind Entwicklungsassets; eine abgeschlossene fotorealistische Asset-Produktion wird damit nicht behauptet.

## Einrichten

Voraussetzungen:

- Eine eigene **Unreal-Engine-5.6-Installation** mit C++-Toolchain. Windows benötigt die zur Engine passende Visual-Studio-C++-Installation, Linux die Unreal-Linux-Toolchain.
- **Blender 4.3 oder neuer** im Suchpfad, alternativ ein expliziter Pfad wie unten.
- **Python 3** für die portablen Prüfungen.
- Für einen eigenständig gebauten Dedicated Server eine Engine-Installation, die Server-Targets unterstützt; gegebenenfalls ein eigener Engine-Quellbuild.

Die Engine und ihre Zugangsdaten werden nicht mitgeliefert. Starte die Befehle im Repository-Hauptverzeichnis.

Windows / PowerShell:

```powershell
./unreal/Tools/bootstrap.ps1 -EngineRoot "C:/Program Files/Epic Games/UE_5.6" -Blender "C:/Program Files/Blender Foundation/Blender 4.3/blender.exe"
```

Linux:

```bash
UE_ROOT=/path/to/UnrealEngine BLENDER=blender bash unreal/Tools/bootstrap.sh
```

Der Bootstrap exportiert die GLBs als tatsächliche FBX- und Texturquellen, baut `NexoMMORPGEditor`, importiert Materialien/Meshes/Animationsclips und erzeugt zwölf Karten. Anschließend prüft ein separater Engine-Smoke-Test die importierten Assets. **Dieser Smoke-Test startet keine spielbare Sitzung und ersetzt keine Gameplay-, Netzwerk- oder Gerätetests.** Die Engine-Berichte liegen danach unter `unreal/Saved/NexoQA/`.

Öffne nach erfolgreichem Bootstrap [NexoMMORPG.uproject](NexoMMORPG.uproject), dann `/Game/Nexo/Maps/Auralis` und starte Play. Bei fehlenden Importen zuerst die Importfehler beheben; noch nicht erzeugte `.uasset`- und `.umap`-Dateien werden nicht als fertige Szenen mitgeliefert.

Nur die FBX-Quellen vorbereiten, ohne Unreal:

```bash
blender --background --factory-startup --python-exit-code 1 --python unreal/Tools/prepare_assets.py --
```

`unreal/SourceAssets/` und generierte Unreal-Binärdateien sind absichtlich in Git ignoriert. Die vorhandenen GLBs und die Konvertierungswerkzeuge bleiben die reproduzierbaren Quellen. Nach Änderungen an GLBs muss der Export vor dem Import erneut laufen.

## Welten und Kampagnenfolge

Die bisherigen Regionen heißen Auralis, Frostspire, Emberforge, Tideglass, Verdant, Umbral, Sunscar und Celestial. Vier neue Gebiete erweitern die Daten und den nativen Weltaufbau:

| Gebiet | Ausrichtung | Kartenname |
|---|---|---|
| Hyper Dimension | Geometrische Dimension mit bewegten Portalelementen | `HyperDimension` |
| Quantum Realms | Quantenlandschaft mit schwebenden Orbitalstrukturen | `QuantumRealms` |
| Devil Haze Sky | Vulkanische Himmelslandschaft mit glühendem Nebel | `DevilHazeSky` |
| Endworld | Zusätzliches Endgame-Gebiet mit Wächter und Abschlussportal | `Endworld` |

In jeder Region sollen drei Resonanzanker aktiviert werden. Wächter müssen besiegt werden, bevor ihr Anker freigegeben wird. Nach allen drei Ankern lässt sich das Portal abschließen; **50 Nexus-Essenz pro Region werden einmalig vergeben**. Anker liefern Items. Endworld öffnet sich nach den Abschlüssen von Hyper Dimension, Quantum Realms und Devil Haze Sky und besitzt zusätzlich einen Boss. Dies ist eine wiederverwendete regionale Kampagnenstruktur, keine bereits produzierte, vollständig vertonte Storykampagne.

Offline werden Fortschritt, Inventar und Erscheinung über einen lokalen Unreal-SaveGame-Slot gespeichert. Online entscheidet der Server über Interaktionen, Inventar und Abklingzeiten. Eine dauerhafte Online-Identität und eine serverübergreifende Datenbank sind noch nicht implementiert.

## Steuerung im nativen Client

| Aktion | Tastatur / Maus |
|---|---|
| Bewegen / Sprinten | WASD oder Pfeile / Shift |
| Kamera / Springen | Maus / Leertaste |
| Anker oder Portal aktivieren | E, in Reichweite |
| Gewählte Fähigkeit / Phasenschritt / Schild | Q / 1 / 2 |
| Menü / Fotomodus | Esc / H |

Das Menü enthält Welt-, Charakter-, Farb-, Fähigkeits- und Grafikauswahl, Inventar sowie Host/Beitreten. Bildschirmtasten bieten Bewegung, Sprint, Sprung, Interaktion und Fähigkeiten; freie Touch-Flächen dienen der Kamera. Gamepad-Achsen und zentrale Aktionen sind belegt. Menüfokus, gleichzeitige Touch-Eingaben und kleine Displays sind Teil der noch offenen Engine-/Geräteabnahme.

**Performance**, **Ausgewogen** und **Cinematic** reduzieren beziehungsweise erhöhen Skalierung und Szenendichte. Die mobile Einstellung ist eine Vorbereitung für schwächere Geräte. Gemessene Bildraten liegen noch nicht vor; Renderingpfad und Plattformprofil müssen auf Zielhardware geprüft werden.

## Android ARM64 / Xiaomi Pad 7

Das Android-Ziel ist eine **ARM64-APK mit ASTC-Texturen im Querformat**. Die Konfiguration aktiviert Vulkan Mobile mit OpenGL-ES-Fallback. Das Android-Basisprofil deaktiviert Lumen, virtuelle Schatten und volumetrischen Nebel; neue Android-Spielstände starten im Performance-Profil. PC-Beleuchtung und Desktopqualität lassen sich deshalb nicht unverändert als mobile Darstellung versprechen. Bestehende GPU-Geräteprofile der Engine können geerbte Werte zusätzlich beeinflussen.

Nach erfolgreichem Editor-Build und Import müssen die von Unreal 5.6 verlangten Android-SDK-/NDK-/Java-Komponenten über die normale Engine-Einrichtung installiert und konfiguriert sein. Danach, unter Windows oder Linux:

```bash
python3 unreal/Tools/package_android.py --engine-root /path/to/UnrealEngine
```

Unter Windows den Engine-Pfad entsprechend ersetzen, zum Beispiel `--engine-root "C:/Program Files/Epic Games/UE_5.6"`. `--dry-run` zeigt bei vorhandener Engine und importierten Maps nur den vorbereiteten UAT-Aufruf. Das Werkzeug baut und kocht alle zwölf Karten, verlangt eine neu erzeugte APK mit ARM64-Bibliotheken und schreibt deren SHA256 in `build/android/packaging-report.json`. Alte APK-Dateien werden nicht als Erfolg des neuen Laufs gewertet. Es erzeugt einen Entwicklungsbuild; Store-Signierung und Veröffentlichung sind eigene Schritte.

**Für diesen Unreal-Client wurde keine APK gebaut:** Der Unreal Editor und die vollständige Unreal-/Android-Toolchain fehlen. Die zusätzliche [Godot-Android-Version](../docs/GODOT_ANDROID.md) hat einen eigenen Buildweg und bestätigt diesen Unreal-Export nicht. Auf einem Xiaomi Pad 7 sind Installation, alle zwölf Gebiete, Avatar-/Itemdarstellung, Kampagnenabschluss, Host/Join und gleichzeitige Touch-Eingaben tatsächlich zu testen. Mindestens 20 Minuten Laufzeit mit Auflösung, Bildrate, Speicher und Temperatur dokumentieren; 30 FPS sind ein Zielwert, kein gemessener Nachweis. Ein iOS-Ziel ist noch nicht eingerichtet.

## Netzwerk prüfen

Nach erfolgreichem Engine-Build und Import kann eine Instanz über das Menü die aktuelle Karte als Listen-Server öffnen. Eine zweite Instanz verbindet sich über `127.0.0.1:7777` oder die erreichbare LAN-Adresse. Den gemeinsamen Kartenwechsel führt der Host aus.

Für einen separaten Serverprozess ist außerdem `NexoMMORPGServer.Target.cs` vorhanden. Ein Editor-basierter Test lässt sich unter Linux beispielsweise so starten:

```bash
"$UE_ROOT/Engine/Binaries/Linux/UnrealEditor" "$PWD/unreal/NexoMMORPG.uproject" /Game/Nexo/Maps/Auralis -server -log -port=7777
"$UE_ROOT/Engine/Binaries/Linux/UnrealEditor" "$PWD/unreal/NexoMMORPG.uproject" 127.0.0.1:7777 -game -log
```

Die Befehle sind vorbereitete Prüfschritte und wurden hier mangels Engine nicht ausgeführt. Für Internetbetrieb sind erreichbare Serveradressen und passende Netzwerkeinstellungen erforderlich. EOS, Konten, Matchmaking, persistente Onlinedaten, Lasttests und der Betrieb eines MMORPG-Backends sind weitere Arbeitspakete.

## Worldscale-Vegetation und Progression

Godot und Unreal lesen dieselbe Datei `Content/Data/worldscale.json`. Sie enthält zwölf Regions-Kits, Profildichten, Sichtweiten, Kollisionsmaße, Freiflächen, Pfade, Wasserlinien und Patrouillen. Die Geometrie der 18 Arten und die Streuung liegen engine-unabhängig in `Public/NexoFlora.h`. Sie werden mit `Tests/flora.cpp` ohne Engine kompiliert und geprüft.

`NexoWorldscale.cpp` übersetzt die Meter-Geometrie (Y oben) in Unreal-Zentimeter (Z oben). Es baut daraus zur Laufzeit `UStaticMesh`es über `FMeshDescription`. Pro Art und Variante entstehen drei HISM-Gruppen: Performance zeigt die erste, Balanced zusätzlich die zweite, Cinematic alle. Kollidierende Arten gehören immer zur ersten Gruppe. Ihre Kapsel-Hindernisse entstehen auch auf Dedicated Servern aus eigenen Zufallsströmen je Eintrag. `M_NexoFlora` aus `Tools/import_assets.py` liefert Vertexfarbe, Leuchten und Wind; `MotionEnabled = 0` friert den Wind ein.

Patrouillen sind `ANexoEnemy`-Instanzen mit `bPatrol`. Sie haben eigenes Modell, Revier, Aggro- und Leinenradius und einen Respawn. Sie geben nur Erfahrung. Wächter geben zusätzlich 60 EP, der Endworld-Boss 250 EP. Stufe, Lebensmaximum und Schadensfaktor stammen aus `NexoRules.h`; die Werte entsprechen dem Godot-Client. Das Feld `Experience` ergänzt den Offline-Speicherstand v1.

Das Gelände erhält dieselben Bodenschichten wie Godot und Unity. `NexoRules::Layers` schreibt Felsanteil an Steilhängen, nasse Uferzonen und eine Fleckenmaske als Vertexfarben. `M_NexoTerrain` mischt damit Bodentextur, Fels und Regionstönung. Infernalische Regionen verwenden Sentinel-Wächter und den Abyssal Archon als Boss. Fünf Tiere ziehen pro Region Kreise, drei Vögel kreisen über dem Gebiet. Reduzierte Bewegung hält sie an.

**Offen:** UHT, der Modul-Build, der Meshbau zur Laufzeit, das Materialskript und die visuelle Prüfung der Dreieckswindung brauchen eine Unreal-Installation. [Godot-Belege und Budgets](../docs/qa/WORLDSCALE_2026-10-25.md)

## Verifikation und Berichte

Ohne Engine:

```bash
python3 unreal/Tools/verify.py
python3 scripts/update-project-status.py --check
python3 scripts/generate-weekly-status.py --run-checks
```

Nach dem Blender-Export:

```bash
python3 unreal/Tools/verify.py --require-prepared
blender --background --factory-startup --python-exit-code 1 --python unreal/Tests/fbx_roundtrip.py --
```

Die portablen C++-Tests prüfen unter anderem Terrain, Interaktionsabstände, einmalige Belohnungen, Cooldowns, Endworld-Freischaltung und die Stufenkurve. Der Flora-Test kompiliert mit `-Wshadow` und prüft alle 18 Geometriearten, Windung, Budgets, Freiflächen und Wasserbänder. Die Datenprüfung prüft Katalogbeziehungen und Quellhashes. Die Blender-Stichproben vergleichen Geometrie, Rig, UVs, Gewichte und Animationen. Das Ergebnis unter `build/unreal/verification.json` bleibt ausdrücklich ein **portabler Nachweis**. `--require-engine` verlangt zusätzlich eine gefundene Engine-Installation, führt aber selbst keinen Unreal-Build aus.

Der [Unreal-Workflow](../.github/workflows/unreal-migration.yml) trennt portable CI von einem manuell gestarteten Engine-Lauf auf einem eigenen Linux-Runner mit Label `Unreal-5.6` und gesetztem `UE_ROOT`. [Roadmap](../docs/UNREAL_ROADMAP.md) und [Wochenberichte](../docs/status/README.md) dokumentieren nächste Schritte, Schätzungen und tatsächliche Ergebnisse.

Zur Abnahme gehören anschließend UHT/Editor-Build, Import, PIE, alle zwölf Gebiete, Kampagnenabschluss, zwei Clients mit Server einschließlich Kartenwechsel, Packaging und physische Geräte. Diese Gates bleiben bis zu echten Laufnachweisen offen.

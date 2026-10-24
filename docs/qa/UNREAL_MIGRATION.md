# Unreal-Migration · Prüfstand

Zielversion: **Unreal Engine 5.6**. Dieser Stand beschreibt die native Migration. Die älteren [Browser-/GLB-Nachweise](PHYSICAL_ASSETS_2026-10-23.md) bleiben eigenständige Nachweise für den bisherigen Webclient.

## Was tatsächlich geprüft werden kann

| Bereich | Nachweis | Aussagegrenze |
|---|---|---|
| Zwölf Welten, 42 Modellquellen, neun Fähigkeiten und 100 Farbpresets | `python3 unreal/Tests/test_data.py` prüft Anzahl, IDs, Quell-SHA256 und Datenbeziehungen | Datenbestand; keine laufenden Unreal-Maps |
| Engineunabhängige C++-Regeln | Mit g++ kompiliert und ausgeführt: Terrain, begehbarer Radius, Interaktionsabstände, einmalige Anker/Belohnungen, Endworld-Gate und Cooldowns | Kein UHT- oder Unreal-Modul-Build |
| Tatsächliche FBX-Quellen | Blender exportiert die vorhandenen GLBs und separaten Animationsclips; binäre FBX-Dateien und referenzierte Texturen werden geprüft | Ein FBX-Export ist noch kein Unreal-Import |
| Blender-Rückimport | Stichproben von Full Scout, Mini Scout, Astraeon und Kiste prüfen Geometrie, Abmessungen, Knochen, UVs, Gewichte und Animationen | Export-/Rückimportprüfung; kein Engine- oder Gerätebild |
| Python-/Shell-Werkzeuge | Syntax- und Datenprüfungen für Vorbereitung, Bootstrap und Verifikationsskripte | Unreal-Python-APIs lassen sich ohne Editor nicht ausführen |
| README-Status | `python3 scripts/update-project-status.py --check` | Zahlen stammen aus Daten; kein Engine-Erfolg wird daraus abgeleitet |

Die zusammengefasste lokale Prüfung wird mit `python3 unreal/Tools/verify.py` ausgeführt. `--require-prepared` verlangt zusätzlich die tatsächlichen vorbereiteten FBX-Dateien. Der Bericht liegt unter `build/unreal/verification.json` und benennt die Grenzen seines Nachweises.

Für den Zwischenstand vom 23.10.2026 liegen die tatsächlichen Berichte zu [portablen Regeln und allen 42 vorbereiteten Datensätzen](unreal-migration-2026-10-23/verification.json) sowie zum [Blender-Rückimport](unreal-migration-2026-10-23/fbx-roundtrip.json) im Repository. Exportiert wurden 42 Mesh-FBXs und 135 separate Animations-FBXs. Die Rückimportstichprobe umfasst vier Modelle und 13 Clips mit erhaltener Dauer; sie umfasst nicht alle 135 Clips und keinen Unreal-Import.

Am 24.10.2026 wurden die [portablen Prüfungen einschließlich Android-Artefaktgrenzen](unreal-migration-2026-10-24/verification.json) erneut ausgeführt. Sieben Tests verwenden einen simulierten UAT-Prozess und ZIP-Testdateien, um fehlende, alte und falsch architekturierte APK-Ausgaben abzulehnen. Diese Testdateien sind keine spielbaren APKs. [Zusätzlicher Prüfvermerk mit Quellcommit](unreal-migration-2026-10-24/checks.json)

## Offene Engine-Gates

In der aktuellen Arbeitsumgebung wurde **kein Unreal Editor und kein Unreal SDK gefunden**. Der Quellzugriff auf die Engine konnte über die bestehende GitHub-Verbindung ebenfalls nicht hergestellt werden. Es wurden keine Engine-Zugangsdaten erfunden und keine unbestätigten Downloads als Installation bezeichnet.

Daher bleiben folgende Punkte offen:

- UHT und vollständiger nativer Unreal-C++-Build.
- Ausführung des Unreal-Imports: `.uasset`-Materialien, Meshes, Animationen und zwölf `.umap`-Dateien.
- Start im Editor/PIE, Shaderdarstellung, Kollisionen und Prüfung sämtlicher angebotenen Menüs und Eingaben.
- Vollständige Quest-/Kampagnenfolge einschließlich Endworld im Engine-Lauf.
- Zwei oder mehr echte Clients mit Listen-/Dedicated Server, Replikation, Reconnect und Mapwechsel.
- Packaging und Prüfung auf physischen PC-/Handy-Geräten einschließlich Bildrate, Speicher und Touch.
- Android-ARM64-/ASTC-Packaging und Installation auf dem Xiaomi Pad 7; das konfigurierte Profil und der UAT-Aufruf sind noch keine gebaute APK.

Ein vorhandenes Runtime-Modul, RPC-Code oder ein Game-Server-Target ist **kein Nachweis eines betriebenen MMORPGs**. Authentifizierung, persistente Online-Identitäten, Datenbank, Matchmaking, Lasttests, Monitoring und Betrieb sind gesonderte Produktionsarbeit.

## Engine-Abnahme ausführen

[Unreal-Einrichtung](../../unreal/README.md) enthält die Windows- und Linux-Bootstrap-Befehle. Der [Unreal-Workflow](../../.github/workflows/unreal-migration.yml) bietet zwei getrennte Prüfungen:

1. Portable Regeln und Daten auf einem normalen GitHub-Runner.
2. Optional per manueller Ausführung: tatsächlicher Editor-Build und Import auf einem eigenen Linux-Runner mit Label `Unreal-5.6` und gesetztem `UE_ROOT`.

Das zweite Verfahren setzt eine eigene installierte und nutzbare Engine samt Toolchain voraus. Es behauptet auch nach erfolgreichem Import noch keinen bestandenen Mehrclient- oder Gerätetest. Die Berichte müssen tatsächliche Engine-Version, Quellstand, Testschritte und Fehler enthalten.

## Status und Belege aktuell halten

Nach einem zusammenhängenden Schritt werden die passenden Prüfungen ausgeführt, deren Ausgabe dokumentiert und die Quellen separat committet. Der [Wochenbericht](../status/README.md) erfasst den Quellcommit, lokale Datenzahlen und tatsächlich ausgeführte Prozesse. Fehlende Tests bleiben als offen bzw. nicht ausgeführt erkennbar.

[Roadmap mit Wochenzielen](../UNREAL_ROADMAP.md) · [Unreal-Projekt](../../unreal/README.md)

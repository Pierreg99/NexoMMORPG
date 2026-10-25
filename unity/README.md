# NEXO · Unity 6

Neuer Unity-Client des NEXO-Prototyps. Er nutzt dieselben Quellen wie Godot und Unreal: die 46 GLBs, die Kataloge in `unreal/Content/Data`, die Worldscale-Kits aus `worldscale.json` und dasselbe v1-Speicherformat wie Godot. **Ein Lauf im Unity-Editor ist noch nicht nachgewiesen:** In der Entwicklungsumgebung gibt es keinen Unity-Editor. Was ohne Editor prüfbar ist, wird unten tatsächlich geprüft.

## Umfang

| Bereich | Umsetzung |
|---|---|
| Regionen | Zwölf Regionen mit indiziertem 128×128-Gelände und echter Kollision, Fels an Steilhängen, Fleckentönung und nassem Uferstreifen; Himmel, Nebel, Sonne und Fülllicht je Biom; Wasser oder Lava |
| Worldscale-Flora | 18 Geometriearten aus dem portablen Kern. GPU-Instancing in 32-m-Chunks mit drei Dichtegruppen und Sichtweiten je Profil, Wind und Kapselhindernisse. Zufallsströme und Mesh-Seeds sind dieselben wie beim Unreal-Director |
| Kampagne | Drei bewachte Anker, Portal mit einmaligen 50 Essenz, Endworld-Freischaltung und Nexus-Wächter; Journal und Zielhilfe |
| Kampf und Progression | Neun Fähigkeiten mit Abklingzeiten, Schild und Phasensprung; wilde Patrouillen mit Respawn; 30 Stufen mit derselben Kurve wie Godot und Unreal |
| Figuren | Vier Avatare und 100 Farbpaletten aus den gemeinsamen Daten; Lager, Begleitdrache, Reittiere, Besucher und umherziehende Tiere |
| Bedienung | Tastatur/Maus und Gamepad über das Input System (Fallback: Input Manager); Bildschirmtasten auf Mobilgeräten |
| Grafikprofile | Performance / Balanced / Cinematic: 25 % / 60 % / 100 % der nicht kollidierenden Flora, Schatten, Kantenglättung, Akzentlichter, Wolken; weniger Umgebungsbewegung friert Wind, Wasser, Tiere und Wahrzeichen ein |
| Speichern | `Application.persistentDataPath/nexo_progress_v1.json` im Godot-v1-Format; Essenz wird aus echten Abschlüssen abgeleitet |

Bekannte Grenzen dieser ersten Fassung: Die Touch-Steuerung nutzt IMGUI-Tasten und erkennt nur einen Finger gleichzeitig. Die detailreiche Quantum-/Infernal-Architektur, die Klassen-Kits und der Fotomodus des Godot-Clients sind noch nicht portiert. Die vorhandenen Modelle bleiben prozedurale Entwicklungsassets.

## Aufbau

```text
unity/Assets/Nexo/Runtime/Core/     engine-unabhängiger Kern (kein UnityEngine): Regeln, Flora, Kataloge, Kampagne, JSON
unity/Assets/Nexo/Runtime/Unity/    MonoBehaviours: NexoGame (+World, +Hud), Spieler, Kreaturen, Flora-Renderer, Assets, Eingabe
unity/Assets/Nexo/Resources/Shaders Flora (Wind, Instancing), Terrain, Himmel, Oberflächen/Wasser/Lava (Built-in Render Pipeline)
unity/Assets/Nexo/Editor/           Menü „NEXO“: Projekt einrichten, Android-APK bauen
unity/Tests/                        .NET-Tests des Kerns, C++-Paritätsreferenz, Typprüfung der Unity-Schicht
```

`NexoFlora.cs` ist eine zeilengenaue Portierung von `unreal/Source/NexoMMORPG/Public/NexoFlora.h`. Der Test vergleicht beide Implementierungen. Dabei stimmen **alle 143.466 Vertices** von 138 Modellvarianten überein, außerdem 2.772 Geländehöhen und 900 Streuinstanzen (Toleranz 1e-9).

## Einrichten

Voraussetzungen: **Unity 6** (getestet wird gegen die API ab 6000.0) mit Android Build Support. Die Pakete `com.unity.cloud.gltfast` und `com.unity.inputsystem` werden über `Packages/manifest.json` geladen.

```bash
python3 scripts/prepare-unity-assets.py          # GLBs, Kataloge und Texturen nach Assets/StreamingAssets/Nexo
```

1. `unity/` im Unity Hub öffnen.
2. Falls Unity nach dem Input System fragt, dem Neustart zustimmen. „Both“ unter *Active Input Handling* funktioniert ebenfalls.
3. Menü **NEXO → Projekt einrichten**: Das erzeugt `Assets/Nexo/Scenes/Nexo.unity`, die Build-Einstellungen, Linear Color Space, Android ARM64/IL2CPP und die immer eingebundenen Shader. Dazu gehören die glTFast-Shader für Laufzeitimporte.
4. Play drücken. Ohne Szene erzeugt ein Bootstrap den Spielzustand auch in einer leeren Szene.

Android-APK (Batch):

```bash
Unity -batchmode -quit -projectPath unity -executeMethod Nexo.Editor.NexoSetup.BuildAndroid
```

Die Ausgabe liegt unter `unity/Builds/Android/Nexo-unity-arm64.apk`. Ein solcher Build, die Installation und ein Lauf auf dem Xiaomi Pad 7 sind noch nicht durchgeführt.

## Steuerung

| Aktion | Tastatur / Maus | Gamepad |
|---|---|---|
| Bewegen / Sprinten | WASD oder Pfeile / Shift | Linker Stick / Stick-Klick |
| Kamera | Rechte Maustaste halten und ziehen | Rechter Stick |
| Springen | Leertaste | A / unten |
| Anker oder Portal | E | B / rechts |
| Gewählte Fähigkeit | Q | X / links |
| Phasensprung / Schild | 1 / 2 | Schultertasten |
| Menü | Esc | Start |

## Prüfen ohne Unity-Editor

```bash
python3 unity/Tools/verify.py --require-staged
```

Die Prüfung erzeugt eine C++-Referenz aus den Unreal-Headern und führt den Kern mit .NET 8 (C# 9, wie Unity 6) aus. Geprüft werden die Parität mit C++, die echten Kataloge, alle zwölf Worldscale-Layouts (38.110 Objekte, Freiflächen, Hindernisse) und eine komplette 12-Regionen-Kampagne mit genau 600 Essenz. Dazu kommen einmalige Belohnungen, Speichern und Laden sowie die Migration alter Spielstände.

Danach wird die gesamte Unity-Laufzeitschicht gegen die UnityEngine-Referenzassemblies kompiliert, einmal mit und einmal ohne Input System. Als Gegenprobe wurde eine absichtlich falsche API-Nutzung abgelehnt. glTFast und das Input System sind dabei durch Signatur-Stubs ersetzt (`Tests/EngineCompileCheck/Stubs`). Der Bericht liegt unter `build/unity/verification.json`.

**Nicht abgedeckt:** der Unity-Import, die Shaderkompilierung, das Editor-Skript, der Spielbetrieb, das Rendering und Geräte. Diese Abnahmen brauchen eine Unity-Installation. [Prüfbericht](../docs/qa/WORLDSCALE_2026-10-25.md)

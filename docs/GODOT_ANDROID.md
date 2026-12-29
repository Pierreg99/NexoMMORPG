# NEXO · Godot Android

Die Godot-Variante ist ein eigener nativer Client mit denselben Modell- und Weltkatalogen wie die Unreal-Migration. Sie ersetzt weder den bisherigen Browser-Prototyp noch das Unreal-Projekt. Ziel ist eine **ARM64-Entwicklungs-APK für Android**, einschließlich Xiaomi Pad 7, mit dem Compatibility-/OpenGL-ES-Renderer.

Das Skript erzeugt die signierte Entwicklungs-APK unter `build/android-godot/Nexo-arm64-debug.apk`. Sie enthält 24 Welten mit lokalem Fortschritt. Über **Menü → Reise → Zeitreise** lassen sich auf sechs Planeten jeweils drei Epochen besuchen. Die Größe und die SHA-256-Prüfsumme stehen im Bericht jedes Exports. [Bilder und Prüfablauf](qa/GODOT_PLANETS_TIME_TRAVEL.md)

Ab Version 0.3.4 findest du unter **Menü → Grafik → Anzeige → Fotomodus → Motiv** die Tiere in deiner Nähe. Ziehe zum Drehen, tippe auf **Ausblenden** für eine freie Vorschau und auf **Einblenden** für die Aufnahme. [Bilder und mobile Grafik](qa/GODOT_WILDLIFE.md)

Ab Version 0.3.3 kannst du die goldenen Pfeile im Spiel gedrückt halten, um Tasten und Fähigkeiten für **Reise** und **Kampf** einzurichten. Ein kurzer Tipp wechselt die Belegung. [Touch-Editor und Geräteprüfung](qa/GODOT_TOUCH.md)

## Voraussetzungen

- **Godot 4.6.3 Standard** und die dazu passenden Android-Exportvorlagen. Im Editor lassen sich diese über *Editor → Manage Export Templates* installieren. [Offizieller Download](https://github.com/godotengine/godot-builds/releases/tag/4.6.3-stable)
- Java 17 oder neuer mit `java` und `keytool`. Der hier verwendete vorgefertigte APK-Export benötigt weder einen NDK- noch einen Gradle-Quellbuild.
- Android SDK mit **Platform Tools**, **Build Tools 36.0.0** und **Platform 36**. Nach der üblichen Einrichtung der Android Command-line Tools:

```bash
sdkmanager "platform-tools" "build-tools;36.0.0" "platforms;android-36"
sdkmanager --licenses
```

Die verwendeten Godot-Vorlagen setzen **Android 7.0 / API 24** voraus und zielen auf API 36. Bei diesem Export ohne Gradle bleiben Min-/Target-SDK-Felder im Preset leer, damit die zur Engine passenden Vorgaben greifen.

## Projekt öffnen

```bash
python3 scripts/prepare-godot-assets.py
godot --editor --path godot
```

Die Vorbereitung prüft die Quell-SHA256 und kopiert die 46 vorhandenen GLBs, gemeinsame JSON-Kataloge, 24 Höhenfelder und die benötigten Texturen in das ignorierte Godot-Assetverzeichnis. Es werden keine doppelten Modellquellen eingecheckt. Nach Änderungen an den ursprünglichen Assets muss die Vorbereitung erneut laufen; `--check` erkennt einen veralteten Stand.

## APK bauen

Vom Hauptverzeichnis des Repositories aus:

```bash
python3 scripts/export-godot-android.py --android-sdk /path/to/android-sdk --java-home /path/to/java
```

Alternativ werden `ANDROID_SDK_ROOT` beziehungsweise `ANDROID_HOME` und `JAVA_HOME` verwendet. Ohne `JAVA_HOME` leitet das Werkzeug den Java-Pfad vom vorhandenen `java`-Programm ab. `--godot /path/to/godot` wählt eine bestimmte Engine-Datei; `--java-sdk` ist ein Alias für `--java-home`.

Ausgaben:

- `build/android-godot/Nexo-arm64-debug.apk`
- `build/android-godot/godot-android-report.json`
- `build/android-godot/godot-android-export.log`

Das Werkzeug bereitet die Assets vor, importiert sie mit Godot und exportiert das Preset **Android ARM64**. Es verlangt eine tatsächlich neu erzeugte APK, prüft deren ARM64-Bibliotheken, die gemeinsamen Kataloge, alle Höhenfelder, die Landschaftstexturen und das Lizenzverzeichnis, die Android-Signatur und die Paketdaten mit `apksigner` und `aapt2`. `zipalign` prüft zusätzlich die 16-KiB-Ausrichtung der nativen Bibliotheken im APK-Archiv. Erst nach diesen Prüfungen ersetzt die neue APK die letzte erfolgreiche Ausgabe. Ein fehlgeschlagener Lauf schreibt einen Fehlerbericht und gibt einen Fehlerstatus zurück.

Die Prüfung umfasst auch alle mitgelieferten Shaderressourcen. Direkt gepackte Shader müssen den Quellen entsprechen; bei konvertierten Ressourcen muss die Export-Zuordnung auf eine tatsächlich vorhandene Paketdatei zeigen.

`--skip-import` ist nur für einen bereits erfolgreich importierten, unveränderten vorbereiteten Assetstand vorgesehen. Nach Änderungen an GLBs oder Projekteinstellungen ohne diesen Schalter bauen.

Der Wrapper wurde unter **Linux** ausgeführt. Er unterstützt Windows-Pfade und isoliert dort Editor-Konfiguration und Android-Vorlagen; dieser Windows-Ablauf ist noch nicht praktisch geprüft. Unter macOS die Android-Pfade im Godot-Editor konfigurieren und dort das Export-Preset verwenden.

## Signatur und Installation

Die Paketkennung lautet **`com.pierreg99.nexo.godot`**. Dadurch lässt sich diese Variante getrennt vom Unreal-Client installieren. Die APK erhält eine lokale **Entwicklungssignatur**, keine Store-/Produktionssignatur. Der Keystore bleibt unter `~/.local/share/nexo/development-signing/` außerhalb des Repositories und wird nicht in Downloadarchive aufgenommen. Auf demselben Rechner bleibt diese Entwicklungsidentität bei weiteren Builds erhalten; auf einem anderen Buildrechner kann sie sich unterscheiden.

Mit einem per USB freigegebenen Android-Gerät:

```bash
adb devices
adb install -r build/android-godot/Nexo-arm64-debug.apk
```

Wenn bereits eine APK mit anderer Signatur installiert ist, akzeptiert Android sie nicht als Update. Eine Deinstallation entfernt auch den lokalen Spielstand; diesen vor einem solchen Wechsel sichern. Für öffentliche Store-Versionen sind eine eigene dauerhafte Release-Signatur und ein separater Veröffentlichungsprozess erforderlich.

## Aussagegrenzen

Ein bestandener APK-Export belegt noch keinen Start auf einem physischen Xiaomi Pad 7. Installation, Kamera, gleichzeitige Touch-Eingaben, alle 24 Welten und die drei Epochen, Questabschluss, Speicherfortsetzung und längere Spielzeiten müssen auf dem Zielgerät geprüft werden. Gemessene Bildraten, Speicherbedarf und Temperaturwerte gehören in den Gerätebericht.

Die verwendete vorgefertigte Godot-4.6.3-Vorlage liefert bei `aapt2` einen Hinweis auf einen ungenutzten Ressourcenverweis auf `themed_icon.xml`. Dieser Hinweis bleibt im Exportbericht sichtbar. Signatur-, Manifest- und Archivprüfungen laufen dennoch separat; die APK wird nicht nachträglich verändert, um den Hinweis zu unterdrücken.

Die Godot-Version beginnt als lokal spielbarer Prototyp. Konten, produktive Online-Persistenz und ein MMORPG-Serverbetrieb werden durch den APK-Export nicht bereitgestellt. Die vorhandenen GLBs bleiben Entwicklungsassets; eine garantierte fotorealistische Darstellung auf jedem Gerät wird nicht behauptet.

[Projekt-README](../README.md) · [Web-/MJS-Deployment](WEB_DEPLOY.md) · [Roadmap](UNREAL_ROADMAP.md)

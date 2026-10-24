# Godot-Kampagne · 24.10.2026

Das native Godot-Spiel ergänzt ein Kampagnenjournal mit allen zwölf Regionen, Abschlussständen und Endworld-Sperre. Das HUD zeigt das nächste lokale Ziel mit Entfernung und kamerabezogener Richtung; ein Ring und eine Beschriftung markieren es in der Welt. Nach einem Gebietsabschluss bietet das Journal die nächste offene Region an. Fotomodus blendet die Zielmarkierung aus.

Dieser Bericht hält den Kampagnenstand und seine damalige APK fest. Der folgende [Grafikpass](GODOT_GRAPHICS_2026-10-24.md) enthält neuere Aufnahmen, erneut bestandene Kampagnentests und eine aktualisierte APK mit eigener Prüfsumme.

Besiegte Ankerwächter und der Endworld-Boss bleiben jetzt auch nach Regionswechsel oder Neustart besiegt. Zuvor konnte ein Neustart zwischen Kampf und Anker-/Portalaktivierung einen bereits besiegten Gegner samt Beute erneut erzeugen. Das bestehende v1-Saveformat erhält zusätzliche Niederlagenflags. Ältere Spielstände leiten diese aus aktivierten Ankern und einer abgeschlossenen Endworld ab; bereits vorhandene Fortschritte gehen nicht verloren.

## Vollständiger Engine-Durchlauf

Der [Kampagnenbericht](godot-campaign-2026-10-24/campaign.json) bestätigt **zwölf tatsächlich abgeschlossene Regionen, genau 600 Essenz und 93 erfolgreiche Fähigkeiten** in Godot 4.6.3. Der Test setzt keine Gebiete direkt auf abgeschlossen und tötet keine Gegner durch Änderung ihrer Lebenspunkte. Er benutzt die tatsächlichen Kampf-, Interaktions- und Speichermethoden des Spiels.

Geprüft werden lebende Wächter vor der Ankeraktivierung, fehlende Anker am Portal, die drei Endworld-Voraussetzungen, der Endboss vor dem Abschluss, Abklingzeiten und einmalige Belohnungen. Vier Fortsetzungen in neu erzeugten Spielszenen laden echte temporäre Save-Dateien. Zusätzlich wird ein abgeschlossener Save ohne neue Niederlagenflags als älterer v1-Spielstand geladen: alle 36 Wächter und der Endboss bleiben besiegt, erneute Angriffe erzeugen keine weitere Beute. Journal und Zielhilfe melden den vollständigen Abschluss.

Positionen und Abklingzeit werden gezielt gesetzt; die Physikverfolgung ist für diesen deterministischen Ablauf deaktiviert. Der Test belegt die Integration der Spielregeln, keine manuelle Navigation, Echtzeit-Schwierigkeit, Tablet-Leistung oder Online-Funktion. Er verwendet ausschließlich eine eigene temporäre Save-Datei und verändert den normalen Spielstand nicht.

```bash
godot --headless --path godot --script res://tests/campaign_test.gd -- --campaign-report=/absolute/path/campaign-report.json
```

Der [bestehende Szenen-/Asset-Test](godot-campaign-2026-10-24/runtime.json) besteht weiterhin mit allen 42 Modellen, 135 Clips, zwölf Weltaufbauten mit Physik-Bodenkontakt, Fähigkeiten, Items, Touch-Routing und Speicherfortsetzung. Der Kampagnentest ist zusätzlich im Godot-Workflow eingebunden; ein tatsächlicher GitHub-CI-Lauf bleibt wegen des bestehenden Konto-Abrechnungsblocks offen.

## Tatsächliche Oberfläche

![Kampagnenjournal im tatsächlichen Godot-Spiel](godot-campaign-2026-10-24/journal.png)

Die [Bildprüfung](godot-campaign-2026-10-24/visual.json) verwendet echtes X11/OpenGL mit Mesa/llvmpipe. Auralis, Hyper Dimension und Quantum Realms behalten Bodenkontakt und 100 Leben im Lager. Das HUD verdeckt die Bewegungstasten nicht. Zielhilfe und Fotomodus sowie das Menü in einem kleineren Querformat-Viewport bestehen. Der tatsächliche Journal-Screenshot misst 864 × 540 Pixel.

Das ist Desktop-Software-Rendering. Beim Beenden bleiben die beiden bereits bekannten Texturfreigabe-Warnungen von jeweils 87.380 Bytes erhalten. Physisches Xiaomi Pad 7, längere Spielrunde, Bildrate, Akku und Temperatur sind weiterhin offen.

## Aktualisierte Android-APK

Der [neue Exportbericht](godot-campaign-2026-10-24/android.json) bestätigt die signierte ARM64-Entwicklungs-APK mit diesem Kampagnenstand: **121.361.433 Bytes**, API 24+, Ziel-API 36, alle 42 Modellressourcen und vier unveränderte Kataloge. Signatur, Paketkennung und 16-KiB-Archivausrichtung bestehen. Die Entwicklungsidentität bleibt dieselbe wie beim vorherigen Build. Der bekannte Hinweis der Godot-Exportvorlage auf `themed_icon.xml` ist weiterhin dokumentiert.

SHA256: `a75cab9b55235a9281169b2c27d19b0245ed72d6b953e1753450d5468032cb7b`.

Die Datei liegt unter `build/android-godot/Nexo-arm64-debug.apk`. Quellcode und Nachweise werden gepusht; der zuvor mit HTTP 401 gescheiterte GitHub-Release-Dateiupload bleibt offen. Die MJS-Pakete wurden durch diesen ausschließlich nativen Kampagnenschritt nicht verändert. [Quellstand und Prüfsummen der Nachweise](godot-campaign-2026-10-24/provenance.json)

[Godot-Projekt](../../godot/README.md) · [Android-Export](../GODOT_ANDROID.md) · [Vorheriger Asset-/Client-Prüfstand](CLIENTS_2026-10-24.md) · [Roadmap](../UNREAL_ROADMAP.md)

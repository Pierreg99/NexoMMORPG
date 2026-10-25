# MJS-Webversion · schneller statischer Deploy

Die zusätzliche Webdistribution verwendet die vorhandenen, lokal eingebundenen ES-Module (`.mjs`), Three.js und GLBs. Sie benötigt **keinen npm-Build, kein CDN und keine native Engine**. Der neue [Expeditionsstart](../client/quick/index.html) lädt zuerst die Auswahl; das 3D-Spiel beginnt erst nach „Expedition starten“.

Diese Version enthält die **acht bestehenden Browser-Regionen**, vier auswählbare Spieler-Modelle und die lokale Auralis-Quest samt Speicher und Touch. Die vier zusätzlichen nativen Gebiete, eine weitergehende Kampagne und Online-Server werden durch einen Webexport nicht automatisch in diesen Browser-Prototyp übertragen. [Unreal-Stand](../unreal/README.md) · [Godot-Projekt](../godot/README.md)

## Bauen und lokal starten

Node.js 20 oder neuer genügt für den Distribution-Build. Starte die Befehle im Repository-Hauptverzeichnis:

```bash
node scripts/build-web.mjs
python3 -m http.server 8080 --directory build/web
```

Öffne `http://localhost:8080/`. `file://` eignet sich wegen ES-Modulen und GLB-Ladevorgängen nicht. Zum eigentlichen Spielen ist nach dem Deployment kein Node-Prozess erforderlich.

| Profil | Befehl | Umfang |
|---|---|---|
| `play` (Standard) | `node scripts/build-web.mjs --profile play` | Alle acht Browser-Regionen, vier Spieler-Modelle, 15 Kreaturenquellen einschließlich zweier Dämonen, fünf Quest-Requisiten und der Kristall: 25 Modellquellen |
| `full` | `node scripts/build-web.mjs --profile full --out build/web-full` | Gleicher Spielumfang; das Modellstudio enthält alle 46 Katalog-/Pilotmodelle einschließlich übriger Items, Fauna und Reittiere |

Der Ausgabeordner wird ersetzt und muss ein Unterordner von `build/` sein. Die Profile entfernen keine Funktionen aus den eigentlichen Spielquellen. Im erzeugten `play`-Katalog stehen nur Modelle, die in dieser Distribution tatsächlich vorhanden sind. `full` fügt die zusätzlichen Modelle für das Studio hinzu; ein sichtbares Item oder Reittier im Viewer ist noch keine neue Gameplay-Funktion.

Die lokal gemessenen Nutzdaten mit dem Spezies-Overdrive-Pass betragen rund **61,9 MB für `play`** und **80,7 MB für `full`**, unkomprimiert. Die aktuellen ZIP-Größen und Prüfsummen stehen im [Spezies-/Klassen-Prüfstand](qa/OVERDRIVE_SPECIES_CLASSES_2026-10-25.md). Die Distribution entsteht durch einen Kopier-/Prüfbuild. Netzwerk, Hosting-Upload, GPU-Leistung und künftige Assetänderungen beeinflussen tatsächliche Lade- und Deployzeiten. [Modellvergleiche und neuer Prüfstand](qa/PRECISION_OVERDRIVE_2026-10-24.md)

## Veröffentlichen

Lade ausschließlich den Inhalt von `build/web/` beziehungsweise `build/web-full/` auf einen statischen Host. Ein Repository-Upload samt `.git`, Godot-, Unreal-, Konzept- und QA-Dateien ist nicht notwendig. Die Struktur muss erhalten bleiben:

```text
index.html
client/quick/             # MJS-Startauswahl und Webmanifest
client/play-glb.html      # bestehendes Browser-Spiel
client/models-viewer.html
client/graphics/ + logic/ + vendor/
assets/ + data/           # ausschließlich benötigte Laufzeitdateien
asset-manifest.json       # SHA256 und Größe aller Nutzdateien
build-report.json         # tatsächliches Profil, Umfang und Buildzeit
```

Relative URLs unterstützen einen Unterpfad wie `https://example.org/nexo/`. Der Testserver prüft diese Variante ausdrücklich. Der Host muss `.mjs` und `.js` als JavaScript, `.webmanifest` als Manifest/JSON und die binären GLBs unverändert ausliefern. HTML-, JSON- und Moduldateien sollten bei neuen Deployments revalidiert werden; stabile Dateinamen dürfen nicht unbegrenzt unveränderlich gecacht werden.

Der [Pages-Workflow](../.github/workflows/pages.yml) kann die gebaute Distribution veröffentlichen. Die tatsächliche Ausführung setzt verfügbare GitHub Actions und eingerichtetes Pages-Hosting voraus. Ein lokaler Build ist kein Nachweis einer veröffentlichten Pages-Seite.

## Android-Start vom Homescreen

`client/quick/manifest.webmanifest` definiert einen eigenständigen Start mit SVG-Appsymbol, Querformat, relativem `start_url` und einem Scope über die gesamte Distribution. Bei HTTPS beziehungsweise auf `localhost` kann ein unterstützender Android-Browser einen Homescreen-Start anbieten. Ob und wie dieser Eintrag installiert wird, entscheidet der Browser; ein physischer Xiaomi-Pad-7-Installationslauf wurde damit nicht nachgewiesen.

Die MJS-Version ist **keine APK**. Es gibt absichtlich keinen Service Worker und keinen garantierten Offline-Cache. „Lokal gespeichert“ bezeichnet den Quest-/Grafikzustand im Browser, nicht die Verfügbarkeit sämtlicher Modelldateien ohne Netz. Eine native Android-App wird über das separate Godot- beziehungsweise Unreal-Projekt gebaut.

## Tatsächliche Distribution prüfen

Der Builder prüft lokale Modul-/HTML-Abhängigkeiten, Modellkataloge, eingebettete GLB-Ressourcen und erzeugt Content-Hashes. Browserprüfungen benötigen zusätzlich die vorhandenen QA-Abhängigkeiten und Chromium:

```bash
npm --prefix tools/validate ci
node scripts/build-web.mjs --profile play
node scripts/build-web.mjs --profile full --out build/web-full
CHROME_PATH=/usr/bin/chromium node tools/validate/web-distribution-smoke.mjs
```

In einem isolierten Container, dessen Chromium keinen Sandboxstart unterstützt, kann zusätzlich `NEXO_CHROME_NO_SANDBOX=1` erforderlich sein. Der Test serviert ausschließlich die gebauten Dateien unter verschachtelten Pfaden. Er prüft alle acht Regionen, Modelle und Texturen, tatsächliche Touch-Bewegung, Questannahme und Save-Reload sowie das Full-/Mini-/Artefakt-Studio und Manifest-Scope. Externe Laufzeitrequests, HTTP-Fehler oder Konsolenfehler lassen ihn scheitern.

Bericht und tatsächliche Browserbilder entstehen unter `build/web-qa/`. SwiftShader ist eine Software-GPU für diese Funktionsprüfung; Bildraten und die physische Tablet-Abnahme bleiben gesonderte Messungen.

Die gemeinsamen Speziesmodelle enthalten den erweiterten Precision-Overdrive-Pass. Der zusätzliche Klassenstil-Selektor und seine prozeduralen Ausrüstungskits sind derzeit Godot-Funktionen; sie werden durch den Browser-Kopierbuild nicht automatisch übernommen.

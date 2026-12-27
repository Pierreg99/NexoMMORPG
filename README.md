<div align="center">

<p><strong>FANTASY &nbsp; / &nbsp; DRAGONS &nbsp; / &nbsp; EXPLORATION</strong></p>

# NEXO MMORPG

### Vom Nexus bis zur Endworld.

Ein Fantasy-MMORPG in Entwicklung mit **Godot für Android**, einer **MJS-Webversion**, einem neuen **Unity-6-Client** und der **Unreal-Engine-5.6-Migration**.
Die Clients nutzen dieselben vorhandenen Modellquellen; ihr Funktions- und Prüfstand ist unten getrennt beschrieben.

**[Picture Gallery](client/gallery.html) &nbsp; · &nbsp; [Android / Godot](docs/GODOT_ANDROID.md) &nbsp; · &nbsp; [MJS schnell deployen](docs/WEB_DEPLOY.md) &nbsp; · &nbsp; [Unity](unity/README.md) &nbsp; · &nbsp; [Unreal](#unreal-engine-5) &nbsp; · &nbsp; [Roadmap](docs/UNREAL_ROADMAP.md) &nbsp; · &nbsp; [Wochenberichte](docs/status/README.md)**

[![Auralis Basin – tatsächliche WebGL-Aufnahme des Startgebiets mit Nexus, Wald und Spielerfigur](assets/previews/world/auralis.png)](#spielen)

<sub>Auralis Basin · Aufnahme aus dem Browser-Prototyp · keine Unreal-Aufnahme</sub>

<table>
  <tr>
    <td align="center" width="25%"><strong>4</strong><br>Engine-Varianten · Godot · Web · Unity · Unreal</td>
    <td align="center" width="25%"><strong>12</strong><br>native Regionen · 8 im Browser</td>
    <td align="center" width="25%"><strong>38.110</strong><br>Flora- und Set-Dressing-Objekte</td>
    <td align="center" width="25%"><strong>30</strong><br>Spielerstufen</td>
  </tr>
</table>

</div>

## Neu im Godot-Client

**Jede Region ist jetzt eine Großlandschaft von 2 km Durchmesser mit Horizont bis 5 km.** Drachen, Wächter, Helden, Tiere und Feen sind prozedural gebaut, geriggt und animiert. Jede Fähigkeit hat ihre eigene Animation und ihren eigenen Effekt. Die Werte sind mit einem gemeinsamen Modell über alle Clients abgestimmt.

| Bereich | Was es gibt |
|---|---|
| **Großlandschaften** | Je Region ein erodiertes Höhenfeld: 1 km erkundbarer Radius (etwa 190-mal so viel Fläche wie vorher) und bis 1160 m hohe Gipfel. Dazu Seen, Flüsse, Vulkane, Archipele, Dünen, Canyons und Kraterfelder. Das Gelände wird mit Detailstufen gestreamt, Wälder reichen bis zum Horizont, und jede Region hat ihr eigenes Wetter. [Bericht](docs/qa/LANDSCAPES_2026-10-26.md) |
| **Drachenflug** | Rastende Drachen mit Köder und Runenzaumzeug (oder Seelensiegel) bändigen, rufen (N) und reiten: Steigflug bis 220 m, Boost, Feueratem, Fassrolle, Absprung mit Gleiten. Dazu Enterhaken (B), Klettern und Rutschen. [Bericht](docs/qa/DRAGON_FLIGHT_2026-10-27.md) |
| **Anzeige und Controller** | Vollbild (PC: Fenster, randlos, exklusiv, F11; Android: immersiv an oder aus) und fünf Grafikprofile von „Akku · Android“ bis „Ultra · PC“. Einstellbar sind 3D-Auflösung, Bildraten-Limit, Kantenglättung, VSync und eine FPS-Anzeige; beim ersten Start wählt das Gerät das Profil. Controller: sichtbarer Fokus, Menü folgt dem Fokus, Hinweisleiste, Totzone, Vibration und Tastensymbole für Xbox, PlayStation und Nintendo. [Bericht](docs/qa/DISPLAY_CONTROLLER_2026-10-27.md) |
| **Mythische Wesen und Flotte** | Prozedurale, geriggte Gargoyles (Statue → Sturzflug), Vampirfürsten (Fledermaus-Sprung, Blutbann), Chimären (Sprung, Feueratem, Schlangenschwanz) und eine fünfköpfige Hydra als Weltboss, deren Köpfe nachwachsen, wenn der Stumpf nicht brennt. Horte in jeder Großregion. Dazu zehn Schwebefahrzeuge, darunter ein Schwebemotorrad, und sechs Flugzeuge; J und K rufen sie, erneutes Drücken wechselt das Modell, Flugzeuge haben Kanonen. [Bericht](docs/qa/MYTHIC_FLEET_2026-10-27.md) |
| **Reiche, Planeten und Sternentor** | Acht neue Welten nach der Kampagne: Unterwelt, Überwelt, Himmel, Hölle, Dämonenwelt, Fantasiewelt, Mond Selene (38 % Schwerkraft) und Xeno Prime, jede mit eigenem Gelände, Himmel (Monde, Planeten, schwarze Sonne, Regenbogen, Sterne), Gebäuden, Händler, Gegnern und Drachen. Das Sternentor im Reise-Menü springt mit Warp-Tunnel dorthin. Neu: Dämon, Seraph, Seelenwraith, Xenomorph und drei Hydren, acht Drachenarten, fünf Waffen, fünf Rüstungen, acht Materialien und 16 Skins. [Bericht](docs/qa/REALMS_2026-10-27.md) |
| **Steuerung, Waffen, immersives Vollbild** | Touch-Tasten lösen nur noch einmal aus (vorher doppelt durch Androids Maus-Emulation), schwebender Stick unter dem Daumen, Taste „Waffe“. Alle Figuren halten Waffen im selben anatomischen Griff, gekaufte Waffen bleiben nach dem Neustart erhalten. Randloses Bild auf jedem Seitenverhältnis (vorher Balken auf 20:9), Android edge to edge mit Notch-Abstand und ein HUD, das in Ruhe ausblendet. [Bericht](docs/qa/CONTROLS_IMMERSION_2026-10-27.md) |
| **Kurven, Leistung, Grafikvariablen** | Autos lenken weich ein, neigen sich nach der Kurvenkraft, führen mit der Nase und lassen die äußeren Düsen stärker schieben; der Fahrer lehnt sich mit, die Kamera blickt in die Kurve. Flugzeuge rollen erst in die Schräglage und drehen dann mit ihr (langsam wie ein Senkrechtstarter), mit Kondensstreifen und einem Landen-Knopf in der Luft. Der Touch-Stick hat eine Geradeaus-Zone und eine feinere Kennlinie. Die Spiellogik pro Physikschritt sinkt headless um rund 60 %, von 2,5 auf 0,9–1,1 ms (HUD mit 12 Hz, ruhende ferne Gegner). Sichtweite, Vegetationsdichte, Schatten und Sichtfeld sind einzeln einstellbar. [Bericht](docs/qa/VEHICLE_FEEL_2026-11-08.md) |
| **Dein Wappen** | Eine eigene visuelle Identität für Reisende. Im Editor (I, das Wappen im HUD oder das Menü) wählt man unter 5 Schilden, 20 Zeichen und 30 Farben, dazu Hausname und Leitspruch; Wappen und Banner zeigen jede Wahl sofort, Würfeln schlägt passende Entwürfe vor. Das Wappen weht als Banner über jedem gesicherten Territorium, im Moment des Sicherns hochgezogen, und als kleines Rückenbanner. Es steht im HUD, im Identitäts-Panel und auf der Karte. [Bericht](docs/qa/SIGIL_2026-11-07.md) |
| **Territorien und visuelle Identität** | Jede Schicht ist eine durchgehende Landschaft. Die Territorien liegen nebeneinander auf 2,2-km-Kacheln, dazwischen weiche Grenzkämme, jedes mit eigenem Boden und eigenem Wasser. An der Kachelkante geht es auf genau derselben Stelle ins Nachbarterritorium weiter, zu Fuß, im Auto, im Flugzeug oder auf dem Drachen. Jedes der 20 Territorien hat ein eigenes Wappen (Schild, Zeichen, drei Farben), Leitspruch und Beinamen. Dazu kommen wehende Banner an Tür, Pass und Grenzmarke, die golden werden, sobald das Territorium gesichert ist, eine Ankunftskarte, das Wappen im HUD, ein Identitäts-Panel (I) mit Nachbarwappen zum Durchblättern und eine Karte mit Territoriumsquadrat und antippbaren Wappen. [Bericht](docs/qa/TERRITORIES_2026-11-06.md) |
| **Eine Welt** | Alle 20 Welten liegen auf einem Kontinent aus fünf Schichten (Oberwelt, Himmelsschicht, Dimensionen, Tiefe, Weltraum). Benachbarte Regionen teilen eine offene Grenze: Zu Fuß, im Auto, im Flugzeug oder auf dem Drachen geht es am Rand weiter in den Nachbarn, mit gleichem Versatz, gleicher Richtung und gleichem Tempo, nur hinter einem kurzen Schleier. Grenzsteine stehen am tiefsten Pass. Tore gibt es nur noch zwischen den Schichten. Die Weltkarte zeigt den Kontinent. [Bericht](docs/qa/ONE_WORLD_2026-10-28.md) |
| **Verbundene Welten und eigene Starts** | 22 Weltenwege verbinden alle 20 Welten über acht Torarten (Straße, Bergpass, Küstenweg, Abstieg, Himmelsweg, Dimensionsriss, Feenkreis, Sternenaufzug); man kommt am Gegentor an. Jede Welt beginnt an ihrem eigenen Ankunftsgebäude mit Gastgeber, der die Wege nennt. Dazu Stick- und Triggersteuerung für Fahrzeuge, Tempomat und Sinken im Flugzeug, und sichere Spawnpunkte mit Ankunftsschutz. [Bericht](docs/qa/WORLDS_LINKED_2026-10-27.md) |
| **Gegner und Fahrzeuge** | Sechs Gegnerrollen: Grunzer, Koloss mit Bodenschlag, Hetzer, Funkenschütze, Stürmer und Rufer als Heiler. Dazu vier Affixe, gemischte Wildnis-Rudel, Drehen und Schritt passend zum Tempo, Rückstoß und versinkende Gefallene. Fahrzeuge lassen sich rufen (J), haben einen sichtbaren Fahrer, eine Bordkanone und einen Schwebesprung. Treffer wirken durch Hit-Stop und Brandspuren. [Bericht](docs/qa/ROLES_VEHICLES_2026-10-27.md) |
| **Drachen** | Rig mit 47 Knochen, Schuppen- und Membran-Shader, Lauern, Blick zum Spieler, Feueratem; Elder-Form als Boss. [Design-Bilder](docs/qa/DESIGN_2026-10-25.md) |
| **Nexus-Wächter** | Plattenritter mit gravierter Rüstung in **sechs Designs**: Ritter, Templer, Samurai, Gotik, Kristall und Infernal. Das Design wechselt je Region. |
| **18 Heldenklassen** | Von Wächter bis Drachenritter. Jede Klasse hat eigene Werte, ein Passiv, eine Klassenfähigkeit (G / Share) und ein eigenes Rüstungskit. |
| **Fähigkeiten** | 31 eigene Wirk-Animationen für 9 Fähigkeiten, 18 Klassenfähigkeiten und 4 Overdrives. Die 18 Klassenfähigkeiten haben außerdem eigene Effekte, zum Beispiel Hex-Wände, Arkannova, Klingentornado, Lichtlanze, Knochenklauen, Pfeilhagel, Zeitkuppel und Drachenfeuer. |
| **Balance** | `scripts/balance.py` bewertet Schaden, Reichweite, Kontrolle, Schutz und Bewegung pro Sekunde Abklingzeit. Alle Fähigkeiten liegen innerhalb von ±12 %, alle Klassen innerhalb von ±8 %. Die Werte gelten gleich in Godot, Unreal und Unity. |
| **Tiere** | Fuchs, Hirsch-Herde (neu), Greiffalke, Juwelfrosch, Hornkäfer, Glutläufer und Gezeitenläufer. Alle haben ein Skelett, Fell-, Schuppen- oder Chitin-Shader und laufen, galoppieren, hüpfen oder fliegen. |
| **Feen** | Je Region ein leuchtender Pilzring mit vier tanzenden Feen. Der **Feensegen** (E / Y) gibt volles Leben und 20 s mehr Tempo. |

[![Großlandschaften – Luftbild und Wanderblick, tatsächliche Godot-Aufnahmen](docs/qa/landscapes-2026-10-26/vistas-1.jpg)](docs/qa/LANDSCAPES_2026-10-26.md)

[![Prozedurale Tiere – tatsächliche Godot-Aufnahmen](docs/qa/creatures-2026-10-26/animals.jpg)](docs/qa/SKILLS_CREATURES_2026-10-26.md)

<table>
  <tr>
    <td width="50%"><a href="docs/qa/SKILLS_CREATURES_2026-10-26.md"><img src="docs/qa/creatures-2026-10-26/wardens.jpg" width="100%" alt="Sechs Wächter-Designs"></a></td>
    <td width="50%"><a href="docs/qa/SKILLS_CREATURES_2026-10-26.md"><img src="docs/qa/creatures-2026-10-26/fairies.jpg" width="100%" alt="Feenkreis und Fee"></a></td>
  </tr>
</table>

[![Alle 27 Wirkungen im Moment des Auslösens](docs/qa/skills-2026-10-26/skills.jpg)](docs/qa/SKILLS_CREATURES_2026-10-26.md)

[![18 Heldenklassen](docs/qa/heroes-2026-10-26/new-classes.jpg)](docs/HANDOVER.md)

<sub>Echte Godot-4.6.3-Aufnahmen (GL Compatibility, Mesa-Software-Rendering). Es gibt keine Tablet-Aufnahme und keine Bildratenzusage. Tiere, Feen, Wächter-Designs und Klasseneffekte gibt es bisher nur in Godot. Unreal hat Drachen, Ritter-Wächter, Klassen und die Balance-Werte. [Bericht: Fähigkeiten, Balance, Tiere, Feen, Wächter](docs/qa/SKILLS_CREATURES_2026-10-26.md) · [Übergabe](docs/HANDOVER.md)</sub>

## Clients und schneller Deploy

**Gebaut und geprüft:** signierte ARM64-Entwicklungs-APK, zwei MJS-Webpakete und SHA256-Prüfsummen im Arbeitsbereich unter `build/android-godot/` und `build/release/`. Der Release-Dateiupload zu GitHub wurde mit HTTP 401 abgewiesen; ein öffentlicher Paketdownload wird deshalb noch nicht angeboten. [Android selbst bauen](docs/GODOT_ANDROID.md) · [MJS selbst bauen](docs/WEB_DEPLOY.md). Der Lauf auf dem physischen Xiaomi Pad 7 ist noch offen.

| Client | Umfang | Start / Distribution |
|---|---|---|
| **Godot 4.6.3 / Android ARM64** | Zwölf native Großlandschaften (1 km Radius, Horizont 5 km) mit gestreamtem Gelände, Vegetation und Wetter, 18 Heldenklassen, Fähigkeiten mit eigenen Animationen und Effekten, prozedurale Drachen, Wächter, Tiere und Feen, wilde Patrouillen mit 30 Stufen, Kampagnenjournal mit Zielhilfe, Items, Touch und lokale Spielstände; Offline-Prototyp | [Android-Export und Prüfstand](docs/GODOT_ANDROID.md) · [Godot-Projekt](godot/README.md) |
| **MJS / Three.js** | Acht Browser-Regionen, lokale Auralis-Quest, vier Spieler-Modelle und vorhandene Grafikprofile | [Lokal spielen](http://localhost:8080/) · [Deploy-Anleitung](docs/WEB_DEPLOY.md) |
| **Unity 6** | Neuer Client: zwölf Regionen mit Worldscale-Flora, Kampagne, Fähigkeiten, Patrouillen, 30 Stufen, Touch und Godot-kompatiblem Speicherstand; Kern und Typprüfung ohne Editor bestanden, Editor-/Gerätelauf offen | [Einrichtung und Prüfstand](unity/README.md) |
| **Unreal Engine 5.6** | Zwölf Weltdefinitionen und native C++-Spielsysteme mit Worldscale-Flora, Patrouillen, Stufen, prozeduralen Drachen und Wächtern, 18 Heldenklassen, Bossleiste, frei belegbaren Tasten und denselben Balance-Werten; Engine-Build und Mehrclient-Abnahme offen | [Einrichtung](unreal/README.md) · [Prüfstand](docs/qa/UNREAL_MIGRATION.md) |

Die zusätzliche MJS-Distribution benötigt keinen npm-Build und kein CDN. `play` enthält 25 Modellquellen mit rund **61,9 MB**, `full` alle 46 mit rund **80,7 MB**. Das sind Größen des gesamten Pakets; beim Start werden die benötigten Dateien nachgeladen. Der Kopier-/Prüfbuild dauerte hier etwa 0,1–0,6 Sekunden. Upload und tatsächliche Ladezeiten kommen hinzu.

```bash
node scripts/build-web.mjs --profile play
python3 -m http.server 8080 --directory build/web
```

Öffne anschließend `http://localhost:8080/`. Für das vollständige Modellstudio: `node scripts/build-web.mjs --profile full --out build/web-full`. Der Pages-Workflow veröffentlicht die gebaute Webdistribution. Der Android-Homescreen-Start über das Webmanifest bleibt eine Browserfunktion; die MJS-Dateien sind keine APK und garantieren keinen Offlinebetrieb.

Godot lässt sich unabhängig von Unreal öffnen:

```bash
python3 scripts/prepare-godot-assets.py
godot --editor --path godot
```

Die vorbereiteten Godot-Dateien werden aus den vorhandenen GLBs und gemeinsamen JSON-Katalogen erzeugt. Es werden keine zweiten Modellkopien in Git eingecheckt. Ein vollständiger öffentlicher MMORPG-Dienst ist auch mit diesen zusätzlichen Clients noch nicht vorhanden.

**Kampagne:** Das Godot-Journal zeigt den Fortschritt aller zwölf Regionen und die Endworld-Freischaltung. Zielmarker, Kamerarichtung und Entfernung führen zum nächsten Wächter, Anker oder Portal. Ein vollständiger Engine-Test schließt alle zwölf Regionen mit genau **600 Essenz** ab und prüft echte Speicherfortsetzung sowie einmalige Belohnungen. Positionen und Abklingzeiten sind dabei geskriptet; die manuelle Tablet-Runde bleibt offen. [Prüfbericht und tatsächliche Menüaufnahme](docs/qa/GODOT_CAMPAIGN_2026-10-24.md)

### Verfeinerte Assets

**Worldscale · Vegetation, Gelände und Progression:** Alle zwölf nativen Regionen erhalten eigene Vegetations- und Set-Dressing-Kits aus **18 prozedural modellierten Geometriearten** mit zusammen **38.110 Objekten**. Dazu gehören Blumenwiesen, Nadel- und Laubwald, Palmenküste mit Korallen, verschneite Tannen, Kakteenwüste, Sumpf mit Schilf und leuchtenden Pilzen, Basalt und Kristallfelder. Lager, Anker, Portal und die Pfade dorthin bleiben frei. Stämme und Felsen im spielbaren Bereich kollidieren. Der Wind folgt der reduzierten Bewegung, die Dichte den drei Profilen. Das Gelände hat jetzt viermal so viele Dreiecke, Fels an Steilhängen und nasse Uferstreifen. Wilde Patrouillen geben Erfahrung für 30 Stufen, aber keine Items oder Essenz. Eine echte Spielfigur läuft im Test in allen zwölf Regionen physikalisch zu allen Zielen. Die Daten teilen sich Godot, Unity und Unreal. Der Unity-Kern bildet die Flora-Geometrie vertexgenau wie das native C++ ab. Unity- und Unreal-Engine-Läufe sind noch offen. Die neue Godot-APK (126.902.282 Bytes) enthält den Pass. [Vergleiche, Budgets und Prüfstand](docs/qa/WORLDSCALE_2026-10-25.md)

| Vorher | Worldscale |
|---|---|
| ![Verdant Canopy vor dem Worldscale-Pass: kahler Boden mit dünnen Kartenbäumen](docs/qa/worldscale-2026-10-25/verdant-vista-before.jpg) | ![Verdant Canopy nach dem Worldscale-Pass: Nadel- und Laubwald, Farne, Pilze, Stämme und Wiesenflecken](docs/qa/worldscale-2026-10-25/verdant-vista-after.jpg) |
| ![Tideglass Isles vor dem Worldscale-Pass: leerer Sandstrand](docs/qa/worldscale-2026-10-25/tideglass-vista-before.jpg) | ![Tideglass Isles nach dem Worldscale-Pass: Palmen, Dünengras und Büsche am Strand](docs/qa/worldscale-2026-10-25/tideglass-vista-after.jpg) |

![Alle zwölf Regionen nach dem Worldscale-Pass](docs/qa/worldscale-2026-10-25/overview-after.jpg)

<sub>Tatsächliche Godot-4.6.3-Aufnahmen (X11/OpenGL, Mesa-Software-Rendering, Balanced) mit identischer Kamera vorher und nachher. Keine Tablet-Bildratenmessung.</sub>

**Stilisierter Realismus · Licht und Oberflächen:** Geschichtete Wolkenhimmel, kohärent gemischte Boden-PBR-Kanäle, kontrollierter Wasser-/Bodenglanz und dezente Modell-Lichtkanten verbessern die native Darstellung. Alle zwölf Regionen sind in drei Profilen gerendert und geprüft. Das ist ein weiterer Art-Pass; ein Produktionsniveau wie Genshin Impact ist noch nicht erreicht. [Tatsächliche Vergleiche und Prüfstand](docs/qa/STYLIZED_REALISM_2026-10-25.md)

**Precision Overdrive · alle Spezies und Klassenstile:** Alle 26 vorhandenen Figuren-/Kreaturen-/Reittier-/Tiermodelle erhalten passende riggebundene Details. Die 139 betroffenen Animationsclips behalten ihre tatsächlichen Bewegungs-/Zeitdaten; die vier Blocky-Stile behalten Raster und Zweifarbpalette. Im Godot-Menü ergänzen zehn kosmetische Klassenstile die vier Avatare: Guardian, Mage, Support, Artisan, Duelist, Healer, Tracker, Summoner, Collector und Scout. 40 Stil-/Avatar-Kombinationen, Menüauswahl, drei Grafikprofile und Speicherfortsetzung sind geprüft. [Bilder, Abdeckung und Prüfstand](docs/qa/OVERDRIVE_SPECIES_CLASSES_2026-10-25.md)

**Infernalische Ebenen und Waffen:** Devil Haze Sky und Emberforge erhalten gemauerte Torbögen, Fallgitter und Lava außerhalb des Laufbereichs; Celestial, Hyper Dimension und Endworld bekommen steinerne Bögen und Kolonnaden. Zwei neue Dämonenmodelle verwenden fünf Kampfclips. Rissklinge und Höllengleve kommen als Loot ins Inventar und folgen beim Tragen dem animierten Handknochen aller vier Avatare. Die Waffen ergänzen die Darstellung; ein neues Nahkampfsystem ist noch offen. [Tatsächliche Ebenen, Dämonen und Waffen](docs/qa/INFERNAL_REALMS_2026-10-25.md)

![Neue Waffen im tatsächlichen Godot-Renderer](docs/qa/infernal-2026-10-25/weapons-closeup.png)

**Quantum Realms · detailliertere Architektur:** Sechs schwebende Forschungsterrassen und zwei Pylonen erhalten gefaste Gehäuse, gebürstete Legierung, Wartungspaneele, Schraubenköpfe und Deckplatten mit Fugen. Energiegitter rahmen den Orbitalkern. Performance blendet transparente Felder und feine Anbauteile aus; weniger Bewegung friert die Umgebung ein. Die schwebenden Bauten sind Kulisse außerhalb des begehbaren Gebiets. [Galerie und Prüfstand](docs/qa/QUANTUM_REALMS_2026-10-25.md) · [Tatsächliche Nahaufnahme](docs/qa/quantum-2026-10-25/quantum-closeup.png)

![Quantum Realms im tatsächlichen Godot-Renderer](docs/qa/quantum-2026-10-25/quantum-cinematic.png)

**Filmische Aufnahmen im Godot-Spiel:** Der Fotomodus bietet Porträt, Ganzkörper und Panorama, eine langsame Kamerafahrt und die Vorschau der vorhandenen Idle-/Walk-/Run-Animationen. Figurenanimationen lassen sich anhalten; PNGs werden ohne Bedienoberfläche und Gegneranzeigen gespeichert. Weniger Bewegung deaktiviert die automatische Kamerafahrt. [Tatsächliche Spielaufnahmen und Prüfstand](docs/qa/CINEMATIC_CAMERA_2026-10-25.md)

**Precision Overdrive:** Die drei detaillierten Spieler-Avatare erhalten gefaste Sci-Fi-Paneele, einen konturierten Helm, Lichtkanäle und saubere Legierungs-/Gewebeoberflächen. Acht Drachen und zwei Reittiermodelle bekommen passende Resonanzmodule. Der erste Pass reduzierte diese Avatare von 41.044 auf 21.240 Dreiecke. Mit den zusätzlichen Speziesdetails liegen sie jetzt bei **21.636 Dreiecken** je detailliertem Avatar, zuzüglich des gewählten nativen Klassenmoduls; Knochen und Animationsdaten bleiben erhalten.

| Vorher | Precision Overdrive |
|---|---|
| ![Scout vor dem Präzisionspass](docs/qa/precision-overdrive-2026-10-24/scout-before.png) | ![Scout mit gefasten Paneelen, konturiertem Helm und Lichtkanälen](docs/qa/precision-overdrive-2026-10-24/scout-after.png) |

Die Bilder zeigen tatsächliche GLB-Importe in derselben Blender/Cycles-Szene. [Vergleiche, Modellbudgets und geprüfte Pakete](docs/qa/PRECISION_OVERDRIVE_2026-10-24.md)

**Vorheriger Charakter- und Tierpass:** Alle **24 Figuren-/Tiermodelle** wurden überarbeitet: vier Spieler-Modelle, 13 Kreaturen einschließlich Wächter, drei Reittiermodelle und vier Tierarten. Spieler erhielten zusätzliche Visier-, Brust-, Arm- und Beinplatten. Fell, Federn, Haut und Chitin verwenden kleine eingebettete Oberflächenkarten; Drachen bekamen gewölbte Flügelmembranen, Tiere zusätzliche Anatomie- und Silhouettendetails. Die vier Blocky-Varianten behalten ihre Rasterform mit verfeinerten Oberflächen.

| Vorher | Nachher |
|---|---|
| ![Nexus Scout vor dem Charakterpass](docs/qa/characters-animals-2026-10-24/scout-before.png) | ![Nexus Scout mit zusätzlichen Visier- und Rüstungsdetails](docs/qa/characters-animals-2026-10-24/scout-after.png) |
| ![Fuchs vor dem Tierpass](docs/qa/characters-animals-2026-10-24/fox-before.png) | ![Fuchs mit zusammenhängendem Rumpf, Fellbüscheln, Pupillen und Zehen](docs/qa/characters-animals-2026-10-24/fox-after.png) |

Die Bilder rendern die tatsächlichen GLBs bei gleicher Kamera, Beleuchtung und Animationszeit. Alle 42 Modelle bestehen die glTF-Prüfung ohne Fehler oder Warnungen. Die 129 betroffenen Animationsclips behalten ihre tatsächlichen Bewegungs- und Zeitdaten; Godot lädt weiterhin alle 135 Clips. [Drachenvergleich, Prüfberichte und aktualisierte Pakete](docs/qa/CHARACTERS_ANIMALS_2026-10-24.md)

**High Voltage · Godot-Grafikpass:** Farbige Energieflächen behalten ihre Konturen, Figuren erhalten ein kühles Fülllicht, und die zwölf Regionen verwenden abgestimmte Himmel-/Nebelpaletten. Fotografische Bodentexturen werden auf zwei Maßstäben gemischt. Wasser bekommt bewegte Normalen und Blickwinkelreflexionen; Lava eine felsige Kruste mit glühenden Rissen. Das mobile Profil deaktiviert Zusatzlichter und die zusätzliche Bodenprobe. [Echte Vorher/Nachher-Aufnahmen und Prüfstand](docs/qa/GODOT_GRAPHICS_2026-10-24.md)

| Godot vorher | Godot nachher |
|---|---|
| ![Quantum Realms vor dem nativen Grafikpass](docs/qa/godot-graphics-2026-10-24/quantum-before.png) | ![Quantum Realms mit farbigen Energiekonturen und neuem Licht](docs/qa/godot-graphics-2026-10-24/quantum-after.png) |

<sub>Tatsächliches Godot/OpenGL-Rendering bei gleicher Kamera und gesetzter Landmarkenpose. Kein erzeugtes Werbebild und keine Tablet-Bildratenmessung.</sub>

Die Überarbeitung verändert die tatsächlichen Modelle: Wächter erhalten geformte Rüstungsplatten und Finger, Drachen zusätzliche Schuppen-/Augendetails und eingebettete Normalen für ihre Haut. Fotografische Stein-, Rinden- und Stoffoberflächen ergänzen die Materialdetails. Godot verwendet außerdem acht gemeinsam genutzte unregelmäßige Felsformen, Himmelsreflexionen und die tatsächlichen Normal-/Rauheitskarten der Baumrinde.

| Vorher | Nachher |
|---|---|
| ![Shardling vor der Geometrie- und Materialüberarbeitung](docs/qa/clients-2026-10-24/shardling-before.png) | ![Shardling mit modellierten Platten, Fingern und Steinoberfläche](docs/qa/clients-2026-10-24/shardling-after.png) |

Die Vergleichsbilder sind echte Blender/Cycles-Renders der exportierten GLBs in derselben Studioszene. Sie sind keine Konzeptzeichnungen. [Prüfstand und weitere Vergleiche](docs/qa/CLIENTS_2026-10-24.md)

![Quantum Realms im tatsächlichen Godot-Client mit überarbeiteten Assets](docs/qa/clients-2026-10-24/godot-quantum-realms.png)

<sub>Vorheriger Assetstand vor dem Grafikpass · Godot 4.6.3 · echte Desktopaufnahme mit Mesa-Software-Rendering · keine Tablet-Aufnahme oder Bildratenzusage.</sub>

## Unreal Engine 5

Die Migration erweitert die bisherigen Regionen um **Hyper Dimension**, **Quantum Realms**, **Devil Haze Sky** und eine zusätzliche **Endworld**. Die native Projektstruktur und die Importpipeline liegen in [unreal/](unreal/README.md). Die darunter gezeigten Screenshots und Studiobilder stammen aus der bereits vorhandenen Browser-/Blender-Version.

<!-- NEXO_STATUS:START -->
| Unreal-Migrationsdaten | Aktueller Umfang |
|---|---|
| Weltdefinitionen | **12**, einschließlich Hyper Dimension, Quantum Realms, Devil Haze Sky und Endworld |
| Modellquellen für den Import | **46 GLBs**, darunter **4 Spieler-Modelle** und **13 Items** |
| Kosmetische Farbpresets | **100** für vorhandene Full-/Mini-Geometrie; keine 200 individuell modellierten Outfits |
| Fähigkeitsdefinitionen | **9** mit Dauer, Farbe und Abklingzeit |
| Unreal-Editor, Packaging und Mehrclient-Lauf | **Noch nicht nachgewiesen**; siehe [Migrations-Prüfstand](docs/qa/UNREAL_MIGRATION.md) |
<!-- NEXO_STATUS:END -->

**Umsetzungsziel:** animierte 3D-Landschaften, eine lokale Kampagnenfolge mit Quests und Items, Charakter- und Farbwahl, Fähigkeiten, Menüs, Touch-Steuerung und Multiplayer über Listen-/Dedicated Server. Endworld bildet ein zusätzliches Endgame-Gebiet. Serverquellen und Daten allein sind noch kein Nachweis eines funktionierenden Online-MMORPGs.

<details>
<summary><strong>Unreal-Projekt vorbereiten und starten</strong></summary>

Benötigt werden eine eigene Installation von **Unreal Engine 5.6**, die passende C++-Toolchain und **Blender 4.3 oder neuer**. Der Engine-Download ist nicht Bestandteil des Repositories. Die Pipeline erstellt aus den vorhandenen GLBs echte FBX- und Texturquellen, kompiliert das Editor-Target und importiert Modelle, Materialien, Animationen und Karten.

Windows, PowerShell:

```powershell
./unreal/Tools/bootstrap.ps1 -EngineRoot "C:/Program Files/Epic Games/UE_5.6"
```

Linux:

```bash
UE_ROOT=/path/to/UnrealEngine bash unreal/Tools/bootstrap.sh
```

Öffne anschließend `unreal/NexoMMORPG.uproject`. Build, Import und Spielbetrieb müssen in einer Unreal-Installation geprüft werden; in der aktuellen Arbeitsumgebung steht kein Unreal Editor zur Verfügung. [Einrichtung und Prüfschritte](unreal/README.md)
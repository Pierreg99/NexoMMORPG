<div align="center">

<p><strong>FANTASY &nbsp; / &nbsp; DRAGONS &nbsp; / &nbsp; EXPLORATION</strong></p>

# NEXO MMORPG

### Vom Nexus bis zur Endworld.

Ein Fantasy-MMORPG in Entwicklung mit **Godot für PC und Android**, einer **MJS-Webversion**, einem neuen **Unity-6-Client** und der **Unreal-Engine-5.6-Migration**.
Die Clients nutzen dieselben vorhandenen Modellquellen; ihr Funktions- und Prüfstand ist unten getrennt beschrieben.

**[Android / Godot](docs/GODOT_ANDROID.md) &nbsp; · &nbsp; [MJS schnell deployen](docs/WEB_DEPLOY.md) &nbsp; · &nbsp; [Unity](unity/README.md) &nbsp; · &nbsp; [Unreal](#unreal-engine-5) &nbsp; · &nbsp; [Roadmap](docs/UNREAL_ROADMAP.md) &nbsp; · &nbsp; [Wochenberichte](docs/status/README.md) &nbsp; · &nbsp; [Picture Gallery](client/gallery.html)**

[![Auralis Basin – tatsächliche WebGL-Aufnahme des Startgebiets mit Nexus, Wald und Spielerfigur](assets/previews/world/auralis.png)](#spielen)

<sub>Auralis Basin · Aufnahme aus dem Browser-Prototyp · keine Unreal-Aufnahme</sub>

<table>
  <tr>
    <td align="center" width="25%"><strong>4</strong><br>Engine-Varianten · Godot · Web · Unity · Unreal</td>
    <td align="center" width="25%"><strong>24</strong><br>Godot-Welten · 12 Kampagnenregionen</td>
    <td align="center" width="25%"><strong>38.110</strong><br>Flora- und Set-Dressing-Objekte</td>
    <td align="center" width="25%"><strong>30</strong><br>Spielerstufen</td>
  </tr>
</table>

</div>

## Neu im Godot-Client

**Wildtiere in 0.3.4.** In Auralis grasen Hirsch, Hirschkuh und Kalb zusammen. Geh langsam auf die Herde zu und beobachte, wie die Tiere aufhorchen. Öffne mit **H** oder unter **Menü → Grafik → Anzeige → Fotomodus** die Kamera. Wähle unter **Motiv** ein Tier aus der Nähe und speichere ein Bild ohne Bedienfelder. [Tierporträts, Steuerung und Prüfungen](docs/qa/GODOT_WILDLIFE.md)

[![Eine Hirschfamilie mit geflecktem Kalb im Godot-Client](docs/qa/wildlife/family.jpg)](docs/qa/GODOT_WILDLIFE.md)

**Touch-Layouts in 0.3.3.** Tippe die goldenen Pfeile an, um zwischen **Reise** und **Kampf** zu wechseln. Halte sie gedrückt, um den Stick zu verschieben, Tasten zu tauschen oder fünf Fähigkeiten pro Layout auszuwählen. Du erreichst den Editor auch über **Menü → Steuerung → Touch → Touch-Tasten anpassen**. [Anleitung und Spielaufnahmen](docs/qa/GODOT_TOUCH.md)

[![Touch-Editor mit Quantum Echo auf Slot 3](docs/qa/touch/binding.jpg)](docs/qa/GODOT_TOUCH.md)

**Echo · Konter und neue Menüs in 0.3.2.** Nach einer Parade oder einer präzisen Ausweichrolle bleiben drei Sekunden für einen verstärkten Angriff. Tippe für mehr Schaden oder halte für eine Welle, die Gegner festsetzt. Unter **Steuerung** findest du Touch-Optionen und zwei XInput-Vorlagen. **Tasten** speichert Tastatur und Gamepad getrennt. [Bedienung, Grafik und Konter](docs/qa/GODOT_ECHO.md)

**Sternwacht · 24 Geschichten am Lagerfeuer.** Öffne **Menü → Reise → Sternwacht** und folge dem türkisfarbenen Signal. Nach dem ersten Erinnerungsstein kannst du nachts einen zweiten suchen oder zwei Patrouillen besiegen. Kehre zum Feuer zurück, um einen Stern zu entzünden. In der Lagerküche bereitest du dich mit Vorräten aus Truhen und vom Händler auf die nächste Reise vor.

[![Auralis Basin in Godot bei Mittag, Sonnenuntergang und Nacht](docs/qa/sternwacht/zeit.jpg)](docs/qa/GODOT_STERNWACHT.md)

[So funktionieren Rast, Rezepte und Segen](docs/qa/GODOT_STERNWACHT.md) · Die Erweiterung ist im Quellstand ab 0.3.1 enthalten. Die veröffentlichte APK 0.3.0 enthält die Planeten und Zeitreisen.

**Sechs Planeten, drei Epochen.** Öffne **Menü → Reise → Zeitreise**, wähle einen Planeten und eine Epoche und bestätige den Sprung. Folge dem Zeitanker auf der Karte. Zu Fuß löst du die Aktion mit **E**, **Y** am Xbox-Controller oder **Aktion** auf dem Touchscreen aus. Auf Borealis IX kannst du so einen Eiskern versiegeln, später die Aufzeichnung entschlüsseln und in der Zukunft den Ruf der verschollenen Expedition empfangen.

[![Borealis IX, Ferrum, Thalassa und Vespera im Godot-Client](docs/qa/planetary-expeditions/worlds.jpg)](docs/qa/GODOT_PLANETS_TIME_TRAVEL.md)

[Alle Planeten und Grafikvergleiche](docs/qa/GODOT_PLANETS_TIME_TRAVEL.md) · [PC-Build](godot/README.md) · [Android-APK bauen](docs/GODOT_ANDROID.md)

**Jede Region ist jetzt eine Großlandschaft von 2 km Durchmesser mit Horizont bis 5 km.** Drachen, Wächter, Helden, Tiere und Feen sind prozedural gebaut, geriggt und animiert. Jede Fähigkeit hat ihre eigene Animation und ihren eigenen Effekt. Die Werte sind mit einem gemeinsamen Modell über alle Clients abgestimmt.

| Bereich | Was es gibt |
|---|---|
| **Großlandschaften** | Je Region ein erodiertes Höhenfeld: 1 km erkundbarer Radius (etwa 190-mal so viel Fläche wie vorher) und bis 1160 m hohe Gipfel. Dazu Seen, Flüsse, Vulkane, Archipele, Dünen, Canyons und Kraterfelder. Das Gelände wird mit Detailstufen gestreamt, Wälder reichen bis zum Horizont, und jede Region hat ihr eigenes Wetter. [Bericht](docs/qa/LANDSCAPES_2026-10-26.md) |
| **Drachenflug** | Rastende Drachen mit Köder und Runenzaumzeug (oder Seelensiegel) bändigen, rufen (N) und reiten: Steigflug bis 220 m, Boost, Feueratem, Fassrolle, Absprung mit Gleiten. Dazu Enterhaken (B), Klettern und Rutschen. [Bericht](docs/qa/DRAGON_FLIGHT_2026-10-27.md) |
| **Anzeige und Controller** | Vollbild (PC: Fenster, randlos, exklusiv, F11; Android: immersiv an oder aus) und fünf Grafikprofile von „Akku · Android“ bis „Ultra · PC“. Einstellbar sind 3D-Auflösung, Bildraten-Limit, Kantenglättung, VSync und eine FPS-Anzeige; beim ersten Start wählt das Gerät das Profil. Controller: sichtbarer Fokus, Menü folgt dem Fokus, Hinweisleiste, Totzone, Vibration und Tastensymbole für Xbox, PlayStation und Nintendo. [Bericht](docs/qa/DISPLAY_CONTROLLER_2026-10-27.md) |
| **Mythische Wesen und Flotte** | Prozedurale, geriggte Gargoyles (Statue → Sturzflug), Vampirfürsten (Fledermaus-Sprung, Blutbann), Chimären (Sprung, Feueratem, Schlangenschwanz) und eine fünfköpfige Hydra als Weltboss, deren Köpfe nachwachsen, wenn der Stumpf nicht brennt. Horte in jeder Großregion. Dazu zehn Schwebefahrzeuge, darunter ein Schwebemotorrad, und sechs Flugzeuge; J und K rufen sie, erneutes Drücken wechselt das Modell, Flugzeuge haben Kanonen. [Bericht](docs/qa/MYTHIC_FLEET_2026-10-27.md) |
| **Reiche, Planeten und Sternentor** | Neben den zwölf Kampagnenregionen warten Unterwelt, Überwelt, Himmel, Hölle, Dämonenwelt und Fantasiewelt sowie sechs Planeten. Das Sternentor im Reise-Menü führt direkt in die Gegenwart. Die Zeitreise öffnet auf jedem Planeten zwei weitere Epochen. [Erste Reiche](docs/qa/REALMS_2026-10-27.md) · [Planeten und Zeitreisen](docs/qa/GODOT_PLANETS_TIME_TRAVEL.md) |
| **Steuerung, Waffen, immersives Vollbild** | Touch-Tasten lösen nur noch einmal aus (vorher doppelt durch Androids Maus-Emulation), schwebender Stick unter dem Daumen, Taste „Waffe“. Alle Figuren halten Waffen im selben anatomischen Griff, gekaufte Waffen bleiben nach dem Neustart erhalten. Randloses Bild auf jedem Seitenverhältnis (vorher Balken auf 20:9), Android edge to edge mit Notch-Abstand und ein HUD, das in Ruhe ausblendet. [Bericht](docs/qa/CONTROLS_IMMERSION_2026-10-27.md) |
| **Kurven, Leistung, Grafikvariablen** | Autos lenken weich ein, neigen sich nach der Kurvenkraft, führen mit der Nase und lassen die äußeren Düsen stärker schieben; der Fahrer lehnt sich mit, die Kamera blickt in die Kurve. Flugzeuge rollen erst in die Schräglage und drehen dann mit ihr (langsam wie ein Senkrechtstarter), mit Kondensstreifen und einem Landen-Knopf in der Luft. Der Touch-Stick hat eine Geradeaus-Zone und eine feinere Kennlinie. Die Spiellogik pro Physikschritt sinkt headless um rund 60 %, von 2,5 auf 0,9–1,1 ms (HUD mit 12 Hz, ruhende ferne Gegner). Sichtweite, Vegetationsdichte, Schatten und Sichtfeld sind einzeln einstellbar. [Bericht](docs/qa/VEHICLE_FEEL_2026-11-08.md) |
| **Dein Wappen** | Eine eigene visuelle Identität für Reisende. Im Editor (I, das Wappen im HUD oder das Menü) wählt man unter 5 Schilden, 20 Zeichen und 30 Farben, dazu Hausname und Leitspruch; Wappen und Banner zeigen jede Wahl sofort, Würfeln schlägt passende Entwürfe vor. Das Wappen weht als Banner über jedem gesicherten Territorium, im Moment des Sicherns hochgezogen, und als kleines Rückenbanner. Es steht im HUD, im Identitäts-Panel und auf der Karte. [Bericht](docs/qa/SIGIL_2026-11-07.md) |
| **Territorien und visuelle Identität** | Jede Schicht ist eine durchgehende Landschaft. Die Territorien liegen nebeneinander auf 2,2-km-Kacheln, dazwischen weiche Grenzkämme, jedes mit eigenem Boden und eigenem Wasser. An der Kachelkante geht es auf genau derselben Stelle ins Nachbarterritorium weiter, zu Fuß, im Auto, im Flugzeug oder auf dem Drachen. Jedes der 20 Territorien hat ein eigenes Wappen (Schild, Zeichen, drei Farben), Leitspruch und Beinamen. Dazu kommen wehende Banner an Tür, Pass und Grenzmarke, die golden werden, sobald das Territorium gesichert ist, eine Ankunftskarte, das Wappen im HUD, ein Identitäts-Panel (I) mit Nachbarwappen zum Durchblättern und eine Karte mit Territoriumsquadrat und antippbaren Wappen. [Bericht](docs/qa/TERRITORIES_2026-11-06.md) |
| **Eine Welt** | Benachbarte Regionen teilen eine offene Grenze. Zu Fuß, im Auto, im Flugzeug oder auf dem Drachen geht es am Rand mit gleicher Richtung und gleichem Tempo weiter. Planeten haben ihr eigenes Gelände. Sternenaufzüge und die Reisekarte verbinden sie mit der übrigen Welt. [Kontinent](docs/qa/ONE_WORLD_2026-10-28.md) |
| **Verbundene Welten und eigene Starts** | 27 Weltenwege verbinden alle 24 Welten über acht Torarten (Straße, Bergpass, Küstenweg, Abstieg, Himmelsweg, Dimensionsriss, Feenkreis, Sternenaufzug). Man kommt am Gegentor an. Jede Welt beginnt an ihrem eigenen Ankunftsgebäude mit Gastgeber, der die Wege nennt. Dazu Stick- und Triggersteuerung für Fahrzeuge, Tempomat und Sinken im Flugzeug, und sichere Spawnpunkte mit Ankunftsschutz. [Bericht](docs/qa/WORLDS_LINKED_2026-10-27.md) |
| **Gegner und Fahrzeuge** | Sechs Gegnerrollen: Grunzer, Koloss mit Bodenschlag, Hetzer, Funkenschütze, Stürmer und Rufer als Heiler. Dazu vier Affixe, gemischte Wildnis-Rudel, Drehen und Schritt passend zum Tempo, Rückstoß und versinkende Gefallene. Fahrzeuge lassen sich rufen (J), haben einen sichtbaren Fahrer, eine Bordkanone und einen Schwebesprung. Treffer wirken durch Hit-Stop und Brandspuren. [Bericht](docs/qa/ROLES_VEHICLES_2026-10-27.md) |
| **Drachen** | Rig mit 47 Knochen, Schuppen- und Membran-Shader, Lauern, Blick zum Spieler, Feueratem; Elder-Form als Boss. [Design-Bilder](docs/qa/DESIGN_2026-10-25.md) |
| **Nexus-Wächter** | Plattenritter mit gravierter Rüstung in **sechs Designs**: Ritter, Templer, Samurai, Gotik, Kristall und Infernal. Das Design wechselt je Region. |
| **18 Heldenklassen** | Von Wächter bis Drachenritter. Jede Klasse hat eigene Werte, ein Passiv, eine Klassenfähigkeit (G / Share) und ein eigenes Rüstungskit. |
| **Fähigkeiten** | 31 eigene Wirk-Animationen für 9 Fähigkeiten, 18 Klassenfähigkeiten und 4 Overdrives. Die 18 Klassenfähigkeiten haben außerdem eigene Effekte, zum Beispiel Hex-Wände, Arkannova, Klingentornado, Lichtlanze, Knochenklauen, Pfeilhagel, Zeitkuppel und Drachenfeuer. |
| **Balance** | `scripts/balance.py` bewertet Schaden, Reichweite, Kontrolle, Schutz und Bewegung pro Sekunde Abklingzeit. Alle Fähigkeiten liegen innerhalb von ±12 %, alle Klassen innerhalb von ±8 %. Die Werte gelten gleich in Godot, Unreal und Unity. |
| **Tiere** | Fuchs, Rothirsch, Greiffalke, Juwelfrosch, Hornkäfer, Glutläufer und Gezeitenläufer. Wildtiere reagieren auf Nähe, Lauftempo und Angriffe. Im Fotomodus kannst du Fell, Federn und Schuppen aus der Nähe betrachten. |
| **Feen** | Je Region ein leuchtender Pilzring mit vier tanzenden Feen. Der **Feensegen** (E / Y) gibt volles Leben und 20 s mehr Tempo. |

[![Großlandschaften – Luftbild und Wanderblick, tatsächliche Godot-Aufnahmen](docs/qa/landscapes-2026-10-26/vistas-1.jpg)](docs/qa/LANDSCAPES_2026-10-26.md)

[![Fuchs im Fotomodus von Godot 0.3.4](docs/qa/wildlife/photomode.jpg)](docs/qa/GODOT_WILDLIFE.md)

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
| **Godot 4.6.3 / PC und Android** | 24 Welten mit gestreamtem Gelände, Vegetation und Wetter, 18 Heldenklassen, zwölf Kampagnenregionen und sechs Zeitreisen. Offline spielbar mit Touch, Controller oder Maus und Tastatur. | [Windows und Linux x86-64](godot/README.md) · [Android ARM64](docs/GODOT_ANDROID.md) |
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

</details>

### Roadmap und Wochenstand

[Roadmap mit Wochenzielen](docs/UNREAL_ROADMAP.md) · [Wochenberichte](docs/status/README.md) · [Unreal-Prüfstand](docs/qa/UNREAL_MIGRATION.md)

Die Roadmap nennt konkrete Arbeitspakete, Abnahmekriterien und Abhängigkeiten. Der Wochenworkflow erzeugt Berichte aus dem Repository-Stand und versucht nach bestandenen Prüfungen den Merge ausschließlich der erzeugten Berichts-/README-Dateien. Ob ein geplanter Lauf starten und mergen kann, hängt von den GitHub-Actions-Konto- und Repository-Einstellungen ab.

Die Datenzahlen oben werden mit `python3 scripts/update-project-status.py` aktualisiert. `--check` erkennt veraltete README-Angaben. Dabei wird aus vorhandenen Quellen niemals ein bestandener Unreal- oder Online-Test abgeleitet.

**Xiaomi Pad 7 / Unreal:** Android ARM64 mit ASTC-Texturen, Touch und einem sparsamen Grafikprofil ist als Unreal-Ziel vorbereitet. [Unreal-APK bauen und auf dem Tablet prüfen](unreal/README.md#android-arm64--xiaomi-pad-7). Eine Unreal-APK und ein physischer Tablet-Test liegen noch nicht vor; die oben beschriebene Godot-APK ist ein separater Client.

## Hyperfuture · der Godot-Client heute

[![Holo-HUD in Auralis Basin – tatsächliche Godot-Aufnahme](docs/qa/hyperfuture-2026-10-25/hud-title.jpg)](docs/qa/HYPERFUTURE_2026-10-25.md)

- **Offene Welt:** 1 km erkundbar je Region. Dazu kommen Händlerin, Kopfgeld-Geberin, 3–5 Feindlager mit Hauptmann, 10 Truhen, 6 Erinnerungssteine als Wegsteine der Schnellreise und Wildnis-Rudel, die weiter draußen stärker werden.
- **Kampf:** Combos, schwere Schläge, Ausweichen, Parade, Zielerfassung und telegraphierte Gegnerangriffe.
- **Holo-Interface:** Glaspaneele, Neonbalken, Fähigkeitsleiste, Kompass und Minikarte, ein Menü mit sechs Tabs und Steuerungsoptionen.
- **Superkräfte und Welt:** neun Superkräfte und 18 Klassenfähigkeiten mit eigenen Animationen und Effekten, ein fliegender Regionsdrache, prozedurale Tiere, die fliehen, und Feenkreise.

- **Fahrzeuge und Waffen:** vier Hover-Autos, zwei fliegbare Hyperplanes und drei Hyperfuture-Waffen mit Spezialangriffen.

[![Hover-Autos – tatsächliche Godot-Aufnahmen](docs/qa/design-2026-10-25/cars.jpg)](docs/qa/DESIGN_2026-10-25.md)

[Bericht mit echten Aufnahmen und Testumfang](docs/qa/HYPERFUTURE_2026-10-25.md) · [Design-Bilder](docs/qa/DESIGN_2026-10-25.md)

## Spielen

```bash
git clone https://github.com/Pierreg99/NexoMMORPG.git
cd NexoMMORPG
python3 -m http.server 8000
```

**Browser-Referenz:** Öffne **[localhost:8000/client/](http://localhost:8000/client/)**. Three.js, Modelle und Texturen liegen lokal im Repository; zum Spielen sind weder npm noch ein CDN nötig. Der HTTP-Server wird für ES-Module und GLB-Dateien benötigt.

**Dein erster Weg:** Sprich in Auralis mit Neralyth, sammle drei Nexus-Splitter und hole dir einmalig **25 Essenz**. Position, Quest und Inventar werden lokal gespeichert. Region, Reisender, Begleiter und Grafik lassen sich im Spiel auswählen.

| Bewegen | Interagieren | Umsehen | Fotomodus |
|:---:|:---:|:---:|:---:|
| **WASD / Pfeile** · Shift zum Sprinten | **E** | Mausziehen / Touch | **H** · Esc zurück |

Auf Handys stehen Bildschirmtasten bereit. Die verlinkten Galeriebilder öffnen die jeweilige Szene oder das Modell im lokalen Client auf **localhost:8000**. Starte dafür zuerst den Server wie oben beschrieben.

## Die Welt

Die folgenden acht Szenen zeigen den bisherigen Browser-Prototyp. Die vier zusätzlichen Unreal-Gebiete sind im Migrationsdatenbestand beschrieben und hier noch nicht als Editoraufnahmen dargestellt.

Vom gefrorenen Gebirge bis zur warmen Küste: Jedes Biom besitzt eine eigene Geländeform und passende Oberflächen, Felsen, Vegetation oder Wasser. **Auralis ist das Startgebiet mit Quest; die sieben weiteren Regionen sind Erkundungsszenen.** Ihr Besuch überschreibt den Auralis-Spielstand nicht.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=tideglass"><img src="assets/previews/world/tideglass.png" width="100%" alt="Tideglass Isles – Sandbänke, Felsinseln und türkisfarbenes Wasser."></a>
      <h3>Tideglass Isles</h3>
      <p>Sandbänke, Felsinseln und türkisfarbenes Wasser.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=frostspire"><img src="assets/previews/world/frostspire.png" width="100%" alt="Frostspire Peaks – Schneefelder, Granitrücken und blaue Eisspitzen."></a>
      <h3>Frostspire Peaks</h3>
      <p>Schneefelder, Granitrücken und blaue Eisspitzen.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=verdant"><img src="assets/previews/world/verdant.png" width="100%" alt="Verdant Canopy – Hohe Nadelbäume und moosige Felsen."></a>
      <h3>Verdant Canopy</h3>
      <p>Hohe Nadelbäume und moosige Felsen.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=emberforge"><img src="assets/previews/world/emberforge.png" width="100%" alt="Emberforge Range – Dunkler Basalt und glühende Lavaspalten."></a>
      <h3>Emberforge Range</h3>
      <p>Dunkler Basalt und glühende Lavaspalten.</p>
    </td>
  </tr>
</table>

<details>
<summary><strong>Umbral, Sunscar und Celestial entdecken</strong></summary>

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=umbral"><img src="assets/previews/world/umbral.png" width="100%" alt="Umbral Mire – Seichtes Moorwasser und abgestorbene Stämme."></a>
      <h3>Umbral Mire</h3>
      <p>Seichtes Moorwasser und abgestorbene Stämme.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=sunscar"><img src="assets/previews/world/sunscar.png" width="100%" alt="Sunscar Expanse – Windgeformte Dünen und verwitterter Stein."></a>
      <h3>Sunscar Expanse</h3>
      <p>Windgeformte Dünen und verwitterter Stein.</p>
    </td>
  </tr>
  <tr>
    <td colspan="2" valign="top">
      <a href="http://localhost:8000/client/play-glb.html?region=celestial"><img src="assets/previews/world/celestial.png" width="100%" alt="Celestial Reaches – Steinhochland, Quarz und ein weiter Horizont."></a>
      <h3>Celestial Reaches</h3>
      <p>Steinhochland, Quarz und ein weiter Horizont.</p>
    </td>
  </tr>
</table>

</details>

[Alle Regionen im Atlas](http://localhost:8000/client/asset-atlas.html) · [Worldbuilding und Weltkarte](docs/WORLD_MAP.md)

<sub>Die Regionsbilder sind tatsächliche WebGL-Aufnahmen. Die schematische Weltkarte und die Kontaktbögen im Atlas zeigen geplante Orte und Routen.</sub>

## Figuren und Drachen

Im vorhandenen 3D-Katalog gibt es **vier auswählbare Spieler-Modelle** und insgesamt **24 Figurenmodelle**, wenn Drachen, Gegner, Reittiere und Fauna mitgezählt werden. Hinzu kommen elf Item- und sieben Requisitenmodelle. Die Unreal-Pipeline übernimmt alle 42 Modellquellen; ihre Darstellung im Editor ist noch offen.

**Ein Reisender, zwei Proportionen.** Nexus Scout Full und Mini tragen geformte Rüstung, Stoff, Leder und einen gefalteten Umhang. Finger, Verschlüsse und Stiefelprofile sind modelliert. Beide Piloten besitzen 16 Gelenke und die Animationen Idle, Walk und Run.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=nexus-scout-full-pilot"><img src="assets/models/previews/nexus-scout-full-pilot.png" width="100%" alt="Nexus Scout · Full – Die große Variante mit geschichteter Rüstung und separaten Ausrüstungsteilen."></a>
      <h3>Nexus Scout · Full</h3>
      <p>Die große Variante mit geschichteter Rüstung und separaten Ausrüstungsteilen.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=nexus-scout-mini-pilot"><img src="assets/models/previews/nexus-scout-mini-pilot.png" width="100%" alt="Nexus Scout · Mini – Kleinerer Körper, größerer Helm und eigene Proportionen."></a>
      <h3>Nexus Scout · Mini</h3>
      <p>Kleinerer Körper, größerer Helm und eigene Proportionen.</p>
    </td>
  </tr>
</table>

**Dein Begleiter gehört zur Welt.** Wasser, Feuer, Frost und weitere Elemente geben den Drachen unterschiedliche Farben und Silhouetten. Modellierte Dorsalschuppen, Brauen und Zähne ergänzen ihre bestehenden Rigs und Animationen.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=neralyth"><img src="assets/models/previews/neralyth.png" width="100%" alt="Neralyth – Der Wasserdrache und dein erster Kontakt in Auralis."></a>
      <h3>Neralyth</h3>
      <p>Der Wasserdrache und dein erster Kontakt in Auralis.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=pyrax"><img src="assets/models/previews/pyrax.png" width="100%" alt="Pyrax – Der Feuerdrache aus der Emberforge Range."></a>
      <h3>Pyrax</h3>
      <p>Der Feuerdrache aus der Emberforge Range.</p>
    </td>
  </tr>
</table>

<details>
<summary><strong>Sechs weitere Drachen im Studio ansehen</strong></summary>

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=cryovar"><img src="assets/models/previews/cryovar.png" width="100%" alt="Cryovar – Frost · Frostspire Peaks"></a>
      <h3>Cryovar</h3>
      <p>Frost · Frostspire Peaks</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=sylvara"><img src="assets/models/previews/sylvara.png" width="100%" alt="Sylvara – Natur · Verdant Canopy"></a>
      <h3>Sylvara</h3>
      <p>Natur · Verdant Canopy</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=nocthyr"><img src="assets/models/previews/nocthyr.png" width="100%" alt="Nocthyr – Schatten · Umbral Mire"></a>
      <h3>Nocthyr</h3>
      <p>Schatten · Umbral Mire</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=voltaryn"><img src="assets/models/previews/voltaryn.png" width="100%" alt="Voltaryn – Sturm · Sunscar Expanse"></a>
      <h3>Voltaryn</h3>
      <p>Sturm · Sunscar Expanse</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=astraeon"><img src="assets/models/previews/astraeon.png" width="100%" alt="Astraeon – Astral · Celestial Reaches"></a>
      <h3>Astraeon</h3>
      <p>Astral · Celestial Reaches</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=terragon"><img src="assets/models/previews/terragon.png" width="100%" alt="Terragon – Nexus · Entwurf für Auralis"></a>
      <h3>Terragon</h3>
      <p>Nexus · Entwurf für Auralis</p>
    </td>
  </tr>
</table>

</details>

[Alle 42 Modelle im Viewer](http://localhost:8000/client/models-viewer.html?model=nexus-scout-full-pilot) · [Explorer ansehen](http://localhost:8000/client/models-viewer.html?model=nexo-explorer-01) · [Scout-Pipeline](docs/NEXUS_SCOUT_PILOT.md)

<sub>Diese älteren Studioaufnahmen vom 23.10.2026 zeigen den vorherigen GLB-Stand; aktuelle Asset-Vergleiche und eine Godot-Aufnahme stehen oben. Die Modelle bleiben prozedurale Entwicklungsassets. Die 100 Full- und 100 Mini-Skinzeichnungen bleiben separate [2D-Konzepte](docs/SKIN_FACTORY.md).</sub>

## Items

**Metall, Gewebe, Leder und Glas.** Elf Item-GLBs zeigen modellierte Nieten, Platten, Schnürungen, Fassungen und Kettenglieder. Fotografische PBR-Texturen und physikalische Transmission ergänzen die Oberflächen.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-helmet"><img src="assets/models/previews/item-helmet.png" width="100%" alt="Nexus-Helm – Geformte Schale, Wangenplatten, Nieten und Visier."></a>
      <h3>Nexus-Helm</h3>
      <p>Geformte Schale, Wangenplatten, Nieten und Visier.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-shield"><img src="assets/models/previews/item-shield.png" width="100%" alt="Nexus-Schild – Separate Fassung, modellierte Nieten und Plattenfugen."></a>
      <h3>Nexus-Schild</h3>
      <p>Separate Fassung, modellierte Nieten und Plattenfugen.</p>
    </td>
  </tr>
</table>

<details>
<summary><strong>Brustpanzer, Trank und die übrigen sieben Items ansehen</strong></summary>

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-chestplate"><img src="assets/models/previews/item-chestplate.png" width="100%" alt="Brustpanzer – Rüstung mit separaten Platten und Verschlüssen."></a>
      <h3>Brustpanzer</h3>
      <p>Rüstung mit separaten Platten und Verschlüssen.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-potion"><img src="assets/models/previews/item-potion.png" width="100%" alt="Trank – Glaskörper, Flüssigkeit und Halsfassung."></a>
      <h3>Trank</h3>
      <p>Glaskörper, Flüssigkeit und Halsfassung.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-gauntlets"><img src="assets/models/previews/item-gauntlets.png" width="100%" alt="Handschuhe – Gepanzerte Unterarme und modellierte Finger."></a>
      <h3>Handschuhe</h3>
      <p>Gepanzerte Unterarme und modellierte Finger.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-boots"><img src="assets/models/previews/item-boots.png" width="100%" alt="Stiefel – Schaft, Zehenkappe, Sohle und Schnürung."></a>
      <h3>Stiefel</h3>
      <p>Schaft, Zehenkappe, Sohle und Schnürung.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-food"><img src="assets/models/previews/item-food.png" width="100%" alt="Nahrung – Ein Proviantmodell für den Item-Katalog."></a>
      <h3>Nahrung</h3>
      <p>Ein Proviantmodell für den Item-Katalog.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-scroll"><img src="assets/models/previews/item-scroll.png" width="100%" alt="Schriftrolle – Papier, Stäbe, Siegel und Schriftlinien."></a>
      <h3>Schriftrolle</h3>
      <p>Papier, Stäbe, Siegel und Schriftlinien.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-crystal"><img src="assets/models/previews/item-crystal.png" width="100%" alt="Kristall – Das Modell der sammelbaren Nexus-Splitter."></a>
      <h3>Kristall</h3>
      <p>Das Modell der sammelbaren Nexus-Splitter.</p>
    </td>
    <td width="50%" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-amulet"><img src="assets/models/previews/item-amulet.png" width="100%" alt="Amulett – Fassung und einzeln modellierte Kettenglieder."></a>
      <h3>Amulett</h3>
      <p>Fassung und einzeln modellierte Kettenglieder.</p>
    </td>
  </tr>
  <tr>
    <td colspan="2" valign="top">
      <a href="http://localhost:8000/client/models-viewer.html?model=item-artifact"><img src="assets/models/previews/item-artifact.png" width="100%" alt="Artefakt – Ein animiertes Relikt mit separaten Fassungsdetails."></a>
      <h3>Artefakt</h3>
      <p>Ein animiertes Relikt mit separaten Fassungsdetails.</p>
    </td>
  </tr>
</table>

</details>

[Item-Studio öffnen](http://localhost:8000/client/models-viewer.html?category=item)

Kiste, Laterne, Truhe, Wegweiser und Lagerfeuer stehen als GLB-Props in Auralis. Die Quest-Splitter verwenden das Kristallmodell. Ausrüsten und ein vollständiges Gegenstandssystem sind weitere Entwicklungsschritte.

## Grafik nach deinem Gerät

| Profil | Vorgesehen für | Darstellung |
|---|---|---|
| **Cinematic** | Leistungsfähiger PC / Laptop | HDR, Himmelsreflexionen, Schatten, SSAO, Bloom und dichte Vegetation |
| **Ausgewogen** | Laptop | Weniger Vegetation, kleinere Schatten und Bloom ohne SSAO |
| **Performance · Mobil** | Kleine Geräte | Reduzierte Auflösung und Vegetation, ohne Schatten und Nachbearbeitung |

Qualität, Lichtstimmung und reduzierte Bewegung werden lokal gespeichert. Software-WebGL nutzt zusätzlich vereinfachte Materialien. Die Bildrate auf echten PC- und Handy-GPUs ist noch nicht abgenommen. [Profile und Renderpipeline](docs/AURALIS_GRAPHICS.md)

## Projektstand

**Browser-Prototyp, spielbar:** acht einzeln auswählbare Landschaften, die lokale Auralis-Quest, Loot und Spielstand, Touch-Steuerung, Modellwechsel und Fotomodus.

**Vor der Unreal-Migration lokal geprüft:** alle 42 Katalog- und Pilot-GLBs bestehen den Khronos-Validator mit **E0/W0**. Acht Regionen und alle 42 Modelle wurden im Headless-Browser gerendert. Quest, Speicher und Touch-Eingabe sind durch die dokumentierten Tests abgedeckt. [Prüfberichte und echte Aufnahmen](docs/qa/PHYSICAL_ASSETS_2026-10-23.md)

**Unreal-Migration und weitere Produktion:** eigene Quests und gestaltete Orte in den weiteren Biomen, zusammenhängende Regionen, Kampf, Multiplayer, Backend, LODs, Gesichtsmimik und finale Art-Abnahme. Vollständiger Fotorealismus und eine Freigabe auf physischen Endgeräten sind noch nicht erreicht.

## Entwicklung

Der [Hauptkatalog](assets/models/catalog.json) enthält **40 Modelle**, darunter vier archivierte Blocky-Varianten. Mit zwei Scout-Piloten und zwei generischen Rig-Blockouts liegen **44 GLB-Dateien** im Repository; **42** davon sind im Viewer auswählbar. Blender-Skripte erzeugen Geometrie, UVs, Tangenten, Rigs und Clips reproduzierbar.

<details>
<summary><strong>Modelle erzeugen, Studiobilder rendern und lokal prüfen</strong></summary>

Blender **4.3 oder neuer** und Node.js **22 oder neuer** werden für die Asset-Pipeline benötigt. Die dokumentierten Exporte und Studiobilder stammen aus Blender 4.3.2.

```bash
# Katalog und beide Scout-Piloten erzeugen
blender --background --factory-startup --python tools/blender/build_models.py -- --repo .
node scripts/generate-nexus-scout-pilot.mjs

# Die tatsächlichen GLBs importieren und im Studio rendern
blender --background --factory-startup --python tools/blender/render_previews.py -- \
  --repo . --include-pilots --size 384 --samples 32

# Validator-Abhängigkeiten installieren und Exporte prüfen
(cd tools/validate && npm ci)
node tools/validate/validate-models.mjs --catalog assets/models/catalog.json --report assets/models/models-report.json
node tools/validate/validate-pilot.mjs
node scripts/check-nexus-pilot.mjs

# Regeln und lokale Asset-Verweise prüfen
node scripts/test-region-terrain.mjs
node scripts/test-auralis-slice.mjs
node scripts/test-graphics.mjs
node scripts/audit-asset-integrity.mjs
```

</details>

| Weiterarbeiten | Quellen und Referenzen |
|---|---|
| [Asset-Pipeline](docs/ASSET_PIPELINE.md) · [GLB-Vertrag](docs/AVATAR_GLB_CONTRACT.md) | [Landschaftstexturen · CC0](assets/textures/auralis/README.md) |
| [Grafik und Qualitätsprofile](docs/AURALIS_GRAPHICS.md) · [QA](docs/qa/PHYSICAL_ASSETS_2026-10-23.md) | [Metall, Stoff, Leder und Biome · CC0](assets/textures/physical/README.md) |
| [Blockout-Archiv](http://localhost:8000/client/blockout.html) · [Projektpräsentation](http://localhost:8000/client/presentation/index.html) | [Three.js · MIT](client/vendor/three/LICENSE) |

---

<div align="center">

**NEXO MMORPG** · Eine Welt im Aufbau.

[Lokal spielen](#spielen) · [Regionen erkunden](#die-welt) · [Modellstudio](http://localhost:8000/client/models-viewer.html?model=nexus-scout-full-pilot)

</div>

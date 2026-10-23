<div align="center">

<p><strong>FANTASY &nbsp; / &nbsp; DRAGONS &nbsp; / &nbsp; EXPLORATION</strong></p>

# NEXO MMORPG

### Deine Reise beginnt am Nexus.

Erkunde acht Landschaften, begegne deinem Drachen und entdecke eine Fantasy-Welt im Aufbau.
Ein Browser-RPG-Prototyp mit detaillierten 3D-Modellen und fotografischen Oberflächen.

**[Lokal spielen](#spielen) &nbsp; · &nbsp; [Die Welt](#die-welt) &nbsp; · &nbsp; [Figuren & Drachen](#figuren-und-drachen) &nbsp; · &nbsp; [Items](#items) &nbsp; · &nbsp; [Entwicklung](#entwicklung)**

[![Auralis Basin – tatsächliche WebGL-Aufnahme des Startgebiets mit Nexus, Wald und Spielerfigur](assets/previews/world/auralis.png)](#spielen)

<sub>Auralis Basin · Aufnahme aus dem Spiel · Pre-Alpha</sub>

<table>
  <tr>
    <td align="center" width="33%"><strong>8</strong><br>begehbare Regionen</td>
    <td align="center" width="34%"><strong>42</strong><br>Modelle im Viewer</td>
    <td align="center" width="33%"><strong>3</strong><br>Grafikprofile</td>
  </tr>
</table>

</div>

## Spielen

```bash
git clone https://github.com/Pierreg99/NexoMMORPG.git
cd NexoMMORPG
python3 -m http.server 8000
```

Öffne **[localhost:8000/client/](http://localhost:8000/client/)**. Three.js, Modelle und Texturen liegen lokal im Repository; zum Spielen sind weder npm noch ein CDN nötig. Der HTTP-Server wird für ES-Module und GLB-Dateien benötigt.

**Dein erster Weg:** Sprich in Auralis mit Neralyth, sammle drei Nexus-Splitter und hole dir einmalig **25 Essenz**. Position, Quest und Inventar werden lokal gespeichert. Region, Reisender, Begleiter und Grafik lassen sich im Spiel auswählen.

| Bewegen | Interagieren | Umsehen | Fotomodus |
|:---:|:---:|:---:|:---:|
| **WASD / Pfeile** · Shift zum Sprinten | **E** | Mausziehen / Touch | **H** · Esc zurück |

Auf Handys stehen Bildschirmtasten bereit. Die verlinkten Galeriebilder öffnen die jeweilige Szene oder das Modell im lokalen Client auf **localhost:8000**. Starte dafür zuerst den Server wie oben beschrieben.

## Die Welt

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

<sub>Diese Studiobilder zeigen die exportierten GLBs nach dem Import in Blender. Die Modelle sind prozedurale Entwicklungsassets. Die 100 Full- und 100 Mini-Skinzeichnungen bleiben separate [2D-Konzepte](docs/SKIN_FACTORY.md).</sub>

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

**Spielbar:** acht einzeln auswählbare Landschaften, die lokale Auralis-Quest, Loot und Spielstand, Touch-Steuerung, Modellwechsel und Fotomodus.

**Lokal geprüft:** alle 42 Katalog- und Pilot-GLBs bestehen den Khronos-Validator mit **E0/W0**. Acht Regionen und alle 42 Modelle wurden im Headless-Browser gerendert. Quest, Speicher und Touch-Eingabe sind durch die dokumentierten Tests abgedeckt. [Prüfberichte und echte Aufnahmen](docs/qa/PHYSICAL_ASSETS_2026-10-23.md)

**In Entwicklung:** eigene Quests und gestaltete Orte in den weiteren Biomen, zusammenhängende Regionen, Kampf, Multiplayer, Backend, LODs, Gesichtsmimik und finale Art-Abnahme. Vollständiger Fotorealismus und eine Freigabe auf physischen Endgeräten sind noch nicht erreicht.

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

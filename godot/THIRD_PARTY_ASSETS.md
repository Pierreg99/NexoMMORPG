# Engine und Asset-Quellen

Dieser Client verwendet Godot 4.6.3 unter MIT-Lizenz. `LICENSE_GODOT.txt` enthält die Engine-Lizenz, `LICENSE_GODOT_THIRDPARTY.txt` die offiziellen Hinweise zu den Drittanbieterkomponenten dieser Engine-Version.

Die enthaltenen GLBs stammen aus dem bestehenden NEXO-Repository und seinen Blender-Generatoren. Die Paketierung ändert die Rechte an den Spielinhalten nicht. Originalquellen und Prüfsummen stehen in den mitgelieferten `Data/models.json`-Datensätzen.

Die eingebetteten Fell-, Feder-, Haut- und Chitin-Muster werden durch `tools/blender/lifelike_details.py` aus mathematischen Mustern erzeugt. Sie sind zusätzliche Repository-Quellen und keine heruntergeladenen Fotografien. Diese Oberflächendetails verwenden keine Laufzeit-Haarsimulation.

Die 256-Pixel-Normal-/Rauheitskarten für gebürstete Legierung und technisches Gewebe werden durch `tools/blender/overdrive_surfaces.py` erzeugt. Die gefasten Rüstungspaneele stammen aus `tools/blender/precision_geometry.py`.

Die beiden Legierungskarten in `assets/textures/architecture/` sind unveränderte Exporte desselben Generators. Die Quantum-Architektur verwendet sie zusätzlich als eigenständige Godot-Texturen; `godot/scripts/architecture.gd` erzeugt ihre gefasten Gehäuse und geschlossenen Deckplatten.

`tools/blender/infernal_assets.py` erzeugt die beiden Dämonen und die Rissklinge/Höllengleve als eigene Repository-Geometrie. Haut und Legierung nutzen dieselben selbst erzeugten Oberflächenkarten wie die vorherigen Modellpässe. Die Dämonen verwenden den vorhandenen Brute-Knochenvertrag und dessen fünf Animationsabläufe. Die gemauerten Bögen und Waffenständer entstehen in `godot/scripts/realm_art.gd`.

`tools/blender/species_overdrive.py` ergänzt riggebundene Details für die 26 Figuren-/Kreaturen-/Reittier-/Tiermodelle mit vorhandenen Materialien. `godot/scripts/class_art.gd` erzeugt die zehn kosmetischen Klassenstile aus `data/precision-overdrive.json` mit eigener Geometrie und denselben vorhandenen Oberflächenkarten. Es werden keine zusätzlichen externen Assets heruntergeladen.

Fotografische PBR-Texturen: [Poly Haven](https://polyhaven.com/), [CC0 1.0](https://polyhaven.com/license). Verwendet werden `metal_plate`, `denim_fabric`, `brown_leather`, `snow_02`, `coast_sand_01`, `dark_rock_02`, `brown_mud_02`, Rinde aus `bark_brown_02` sowie die Nadelkarten aus `fir_tree_01`. Die vollständigen Download-URLs und SHA256-Prüfsummen liegen im Quellrepository unter `assets/textures/physical/manifest.json` und `assets/textures/auralis/manifest.json`.

Für die Landschaften stammen `leafy_grass`, `aerial_rocks_02`, `jacaranda_tree`, `grass_medium_01`, `fir_tree_01` und `kloofendal_48d_partly_cloudy_puresky` von [Poly Haven](https://polyhaven.com/) unter [CC0 1.0](https://polyhaven.com/license). `landscape/manifest.json` nennt die Originaldateien, SHA-256-Prüfsummen und Bearbeitungsschritte. Die Baumfernsicht entsteht mit `tests/bake_forest.gd` aus den Bäumen des Spiels. `tests/bake_ripples.gd` erzeugt die Wellenkarte. Alle Daten liegen lokal vor.

Für die Sternwacht wurden zwei Tonfolgen mit OpenAI Sound für dieses Projekt generiert. Aus den Aufnahmen entstanden durch Schnitt, Pegelanpassung und Überblendung sieben Stereo-Schleifen und sieben Mono-Effekte (Ogg Vorbis, 32 kHz). Sie liegen in `godot/audio/` und werden lokal abgespielt.

Die vier kurzen Tierlaute in `godot/audio/wild-*.ogg` wurden mit OpenAI Sound für NEXO erzeugt, geschnitten und in Mono mit 32 kHz als Ogg Vorbis gespeichert.

Repository: https://github.com/Pierreg99/NexoMMORPG

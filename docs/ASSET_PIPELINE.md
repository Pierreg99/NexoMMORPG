# 🎨 Game-ready 3D-Pipeline: GLB / glTF 2.0

## Vom Design zur Runtime

```mermaid
flowchart LR
  A["Concept Sheet (2D)"] --> B["Blender: Blockout"]
  B --> C["Retopo + UV"]
  C --> D["Rig + Weights"]
  D --> E["PBR Textures"]
  E --> F["Animation Clips"]
  F --> G["GLB Export"]
  G --> H{"Validation"}
  H -- fail --> C
  H -- pass --> I["Three.js Test Scene"]
  I --> J["Benchmark + Approval"]
```

### Designeingabe: Konzeptblätter

Der Schritt „Concept / Turnaround" ist mit einem konkreten Bestand hinterlegt: Die **Konzeptblätter in
[`assets/models/concepts/`](../assets/models/concepts/)** sind die 2D-Modellierungs-Referenz für diesen
Pipeline-Schritt. Es sind **74 Blätter in 9 Gruppen** (8 Regionsbatches mit je 8 Konzepten, 1 Kreaturenpaket
mit 10) plus **9 Kontaktbögen**, jeweils als SVG-Quelle und PNG-Vorschau. Sie liefern Silhouette,
Massenverteilung, Farblogik (vier Rollen `base`/`secondary`/`trim`/`glow`) und die geplante Clip-Liste
(`Idle`, `Walk`, `Run`, bei Kreaturen zusätzlich `Fly`, `Attack_A`, `Hit`, `Death`).

**Datenvertrag:** Quelle der Wahrheit sind die Briefs unter
[`data/concept-art/`](../data/concept-art/) — eine JSON-Datei je Gruppe (`brief-<groupId>.json`) mit
Namen, Paletten, Rollen, Silhouetten, Clip-Listen und global eindeutigen Dateistems. SVG und PNG werden
daraus abgeleitet; `node scripts/check-concept-art.mjs` prüft Brief, Blatt, Vorschau und Metadaten, der
Index wird mit `node scripts/build-concept-index.mjs` erzeugt.

**Grenze:** Ein Konzeptblatt ist **keine 3D-Datei, keine Textur und kein UV-Set**. Es ersetzt weder
Blockout noch Retopologie, Rigging, Materialien, Animationen oder Export — und aus seiner Existenz folgt
kein Fertigungsgrad.

### Modellierungsgrundsätze

- **glTF 2.0 / GLB** als Auslieferungsformat, `.blend` als bearbeitbare Quelldatei.
- Kreaturen-Rigs statt Humanoid-Rigs: root, pelvis, spine, neck, head, jaw, 4 limb chains bzw. wing roots und Feder-Controller, segmentierter Tail.
- Animations-Clips (Namen-Vorschlag): `Idle`, `Walk`, `Run`, `Attack_A`, `Hit`, `Death`, `Special`; bei Vögeln `Fly`/`WingFlap`.
- Effekte (Flammen, Wasserschweif, Funken) **als separate Partikel/Shader-Ebene** oder getrennte Meshes mit Emissive; nicht alles in eine große transparente Mesh-Hülle backen.
- PBR: base color, normal, ORM (occlusion / roughness / metallic), emissive; Transparenzen sparsam verwenden.
- Ebenmäßige Deformations-Edge-Loops an Flügelwurzel, Hüfte, Hals, Schwanz; keine Selbstüberschneidung in Idle.
- Pufferbudgets **Start-Hypothese, profilieren**: NPC 15–35k Tris bei LOD0, LOD1 ca. 50 %, LOD2 ca. 20 %; 1–2 × 2K Textursets; 20–40 Bones pro einfacherer Kreatur, mehr nur bei Profiling-Budget. Fernsicht optimieren.
- Für Nyxflame Federkanten mit Alpha-Clipping nach Plattformtest; mehrlagige transparente Feuergeometrie begrenzen.

### Gate: GLB „Game-ready“

- [ ] Export ist ein echtes GLB mit Mesh und gültigen Skin/Joint-Daten
- [ ] Material- und Texture-Links eingebettet / erreichbar
- [ ] Orientierung, Größe und origin konsistent
- [ ] Animationen am Originalrig abspielbar, ohne deformierte Gelenke
- [ ] Keine unbeabsichtigte Basisszene, Schrift oder Kartenrahmen
- [ ] glTF-Validator ohne kritische Fehler
- [ ] Three.js `GLTFLoader` lädt, spielt mindestens Idle + Move ab
- [ ] Mobile/Desktop FPS sowie Speicher in definierten Szenen gemessen
- [ ] Dokumentierte Erstellerlaubnis und Asset-Provenienz

### Workflow mit KI-Unterstützung

1. **Agent:** Designbrief, Palette, Variation, Model-Sheet; **Mensch:** Silhouette/Originalität freigeben.
2. **Agent/Tool:** Meshvorschlag; **Mensch:** Geometrie und Rückansichten prüfen.
3. **Blender:** Retopo, UV, Bones, Gewichte; **Mensch:** Deformations-Test.
4. **Automatisierung:** Export, Metadaten-/Rig-Validierung, LOD-Bericht; **Mensch:** Ingame-Review.
5. **GitHub:** PR mit Viewer-Screenshots, Copyright/Provenienz, Performancezahlen, Testlog.

Ein generiertes **Bild allein ist keine 3D-Datei**, und ein Mesh allein noch kein **animierbares GLB**. Ein
Konzeptblatt aus `assets/models/concepts/` ist Designinput für diesen Schritt, kein fertiges Asset.

**Spezifikation & Viewer:** [Khronos glTF Registry](https://registry.khronos.org/glTF/) · [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html).

---

## Automatisierte Blender-Pipeline (Stand 2026-10-22, Branch `3d-models`)

Alle GLBs in `assets/models/` (Avatar, 9 Kreaturen, Mounts) werden **prozedural** von Blender erzeugt. Das sind stilisierte Low-Poly-Platzhalter (Blockout-Qualität, ~1.6–2.5k Tris), **keine** Artist-Assets. Sie erfüllen aber das technische Gate: echtes GLB, Skin + Joints, eingebettete PBR-Materialien, Y-up/Meter, benannte Animations-Clips, Khronos-Validator ohne Fehler, Three.js `GLTFLoader` lädt.

| Teil | Datei |
|---|---|
| Modell-/Rig-Definition (Bones, Clips, Slots, Limits) | `tools/blender/models.json` |
| Blender-Generator (bpy) | `tools/blender/build_models.py` |
| Build + Validierung in einem Schritt | `tools/build_models.sh` |
| Validator (Khronos glTF Validator + Vertragsprüfung) | `tools/validate/validate-models.mjs` |
| Headless-Viewer-Test (Chrome, GLTFLoader, keine Konsolenfehler) | `tools/validate/viewer-smoke.mjs` |
| Vorschau-Renderer (Cycles CPU, headless) | `tools/blender/render_previews.py`, `tools/render_previews.sh` |
| Generierter Katalog (nie von Hand editieren) | `assets/models/catalog.json` |
| CI | `.github/workflows/build-models.yml` |

### Lokal ausführen

Voraussetzungen: **Blender 4.5.9 LTS** (getestet; andere 4.x evtl. ok) und Node ≥ 20.

```bash
# Blender headless installieren (Linux x64)
curl -fsSL https://download.blender.org/release/Blender4.5/blender-4.5.9-linux-x64.tar.xz | tar -xJ -C ~/
export BLENDER=~/blender-4.5.9-linux-x64/blender

(cd tools/validate && npm ci)           # einmalig
tools/build_models.sh                   # alle Modelle bauen + validieren
tools/build_models.sh --only pyrax,nexo-explorer-01
tools/build_models.sh --save-blend build/blend   # zusätzlich editierbare .blend-Quellen
node tools/validate/viewer-smoke.mjs --shots build/shots --clip Walk --t 0.25 --cam "-1,0.45,-0.7"
```

Danach `python3 -m http.server` im Repo-Root und `http://localhost:8000/client/models-viewer.html` öffnen (Modell + Clip wählbar; URL-Parameter `?model=pyrax&clip=Fly`).

### CI

`.github/workflows/build-models.yml` läuft bei Push/PR auf `tools/blender/**`, `tools/validate/**`, `docs/**`, `assets/models/**`, Viewer oder Paletten-Daten sowie manuell (`workflow_dispatch`). Der Job installiert Blender 4.5.9 headless, baut alle GLBs, validiert sie, testet den Viewer in headless Chrome und lädt GLBs, `models-report.json` und Screenshots als Artifact `nexo-glb-models` hoch. Er committet **nicht** zurück; neue Modelle bitte lokal bauen und committen. Blender-Exporte sind nicht byte-identisch reproduzierbar (Inhalt gleich, Bytes können abweichen).

### Konventionen der generierten Dateien

- glTF 2.0 binär, Meter, **Y-up**, Blickrichtung **-Z**, Ursprung zwischen den Füßen auf dem Boden (y = 0).
- Rigid Skinning (1 Bone pro Teil, Flügelmembran mit gemischten Gewichten); Rest-Pose: Avatar A-Pose, Kreaturen stehend mit gespreizten Flügeln.
- Animationen in-place (keine Root-Motion außer Hub bei `Fly`/`Death`), 30 FPS, gesampelt. Loops: `Idle`, `Walk`, `Run`, `Fly`, `WingFlap`; einmalig: `Attack_A`, `Hit`, `Death`.
- Materialien: max. 4 pro Modell, Farben aus `data/dragons.json` bzw. `data/character-skins.json`, Glow-Teile mit Emissive.
- Rigs: `nexo-humanoid-v1` (20 Bones), `nexo-dragon-v1` (28 Bones, geflügelt), `nexo-quadruped-v1` (24 Bones, Vierbeiner ohne Flügel, für Mounts), `nexo-phoenix-v1` (21 Bones), `nexo-prop-v1` (root + 1–3 Teil-Bones, animierte Props). Bone-Namen siehe `tools/blender/models.json`.
- **Flache Ablage:** `assets/models/<id>.glb`, Vorschau `assets/models/previews/<id>.png` – keine Unterordner pro Kategorie. Mount-IDs heißen `mount-<name>`.
- **Sockets:** leere Nodes mit Präfix `socket_`, an einen Bone gehängt. Avatar: `socket_head`, `socket_hand_l`, `socket_hand_r`, `socket_back`; Drachen, Phoenix und Mounts: `socket_saddle`, `socket_head`. Der Validator prüft Pflicht-Sockets pro Rig und dass sie an einem Joint hängen.
- **Statische Props** (`category: "prop"`, IDs `prop-<name>`): ohne Rig (`rig` fehlt in `models.json` und im Katalog), ohne Skin und ohne Clips, ein Mesh-Node `body`, Farben aus `colors` des Eintrags. Ihre Sockets (z. B. `socket_light` der Laterne) hängen am Mesh-Node statt an einem Bone; der Validator prüft das.
- **Animierte Props** (`rig: "nexo-prop-v1"`): Rig `root` + `part_01` (Pflicht) und optional `part_02`/`part_03` (pro Modell in `bones`), max. 3k Tris / 250 KB. `prop-chest` (Deckel auf `part_01`, Scharnier hinten, Clip `Open` einmalig, `socket_loot` an `root`), `prop-banner` (Stoff auf der Kette `part_01..03` mit gemischten Gewichten, Clip `Wave` als Loop), `prop-campfire` (drei Flammen auf `part_01..03`, Clip `Loop`). Vorschau: erster Clip bei 50 %, Truhe `Open` bei 90 %.
- **Blocky-Varianten** (`style: "blocky"`, `variantOf: <original-id>`, IDs `<id>-blocky`, Avatar `explorer-blocky`): Der `models.json`-Eintrag enthält nur id, category, style, variantOf, rig und budget; alle Bauparameter kommen vom Original. Derselbe Builder läuft im Blocky-Pass: jedes Primitiv wird zu genau einem achsenparallelen Quader, dessen Ecken auf einem 0,1-m-Raster liegen (Weltmeter, mind. 1 Zelle, keine Bevels, Flat Shading), starr am Bone des Primitivs. Doppelte bzw. in gleichfarbigen Quadern enthaltene Quader fallen weg. Rig, Bone-Namen, Clips (inkl. `Jump` bei Mounts) und Sockets sind identisch zum Original. Höchstens 2 Materialien (`block_main`, `block_accent`), Farben aus der Original-Palette (Avatar: base/secondary des Skins; Drachen: hide/glow; Mounts: hide/membrane). Budget: ≤ 40 % der Dreiecke des Originals (`budget.tris`). Vorschau in derselben Pose wie das Original.
- **Budgets pro Asset:** optional `budget: {tris, bytes}` im `models.json`-Eintrag (Props: statisch 1500 Tris / 150 KB). Der Validator meldet Überschreitungen als Fehler. Zusätzlich verlangte Clips/Sockets/Bones/Meshes pro Modell stehen in `clips`, `sockets`, `bones`, `meshes` des Eintrags und ergänzen den Rig-Vertrag.
- **Katalog:** `assets/models/catalog.json` wird von `validate-models.mjs --catalog` aus den GLBs gemessen: `{id, category, style, variantOf?, rig?, file, preview, tris, bytes, clips[], sockets[]}`. Kategorie/Stil/variantOf kommen aus `tools/blender/models.json`. Der Viewer liest **nur** den Katalog und filtert nach Kategorie und Stil.

### Vorschaubilder rendern

```bash
tools/render_previews.sh                       # alle Previews (1024², Cycles CPU, ~20 s pro Modell bei 8 Kernen)
tools/render_previews.sh --only mount-emberhound --samples 32
# Animation / Turntable als Einzelbilder, danach z. B. mit ffmpeg zu MP4/GIF:
blender -b --factory-startup --python tools/blender/render_previews.py -- --repo . --size 512 --samples 24 --anim pyrax:Fly:build/anim/pyrax-fly
blender -b --factory-startup --python tools/blender/render_previews.py -- --repo . --size 512 --samples 24 --turntable astraeon:Idle:build/anim/astraeon-turn:48
ffmpeg -framerate 30 -i build/anim/pyrax-fly/%04d.png -pix_fmt yuv420p pyrax-fly.mp4
```

Der Renderer importiert die echten GLBs (zeigt also genau das ausgelieferte Asset), wählt eine typische Pose (Avatar `Walk`, Drachen/Phoenix `Fly`, Pyrax/Terragon `Attack_A`, Mounts `Run`), rahmt die Kamera per Bounding-Box in 3/4-Ansicht und nutzt ein neutrales Studio (Key/Fill/Rim-Area-Lights, Boden mit Schatten). PNGs werden mit `pngquant` (Fallback Pillow) unter ~300 KB gehalten. Cycles CPU, weil EEVEE headless ohne GPU nicht zuverlässig läuft.

### Batch 2: Fauna, Gegner, Items (`tools/blender/nexo_batch2.py`)

Modelle mit `"builder": "batch2"` in `models.json` baut `nexo_batch2.py` (nutzt Part/Animator/Socket-Helfer aus `build_models.py`). Budgets stehen pro Modell in `budget` und werden vom Validator geprüft.

| Rig | Bones | Für | Clips |
|---|---|---|---|
| `nexo-critter-v1` | 15: root, pelvis, spine, chest, head, tail_01/02, upperarm/forearm/thigh/shin _l/_r | `fauna-fox`, `fauna-frog` | Idle + Walk (Fuchs) bzw. Hop (Frosch) |
| `nexo-bird-v1` | 11: root, body, neck, head, tail, wing/wingtip _l/_r, leg _l/_r | `fauna-bird` | Idle, Fly |
| `nexo-insect-v1` | 14: root, thorax, abdomen, head, mandible/elytra _l/_r, leg_{f,m,h}_{l,r} | `fauna-beetle` | Idle, Walk (Dreifuß-Gang) |
| `nexo-brute-v1` | 20, **bone-kompatibel mit `nexo-humanoid-v1`** | `enemy-shardling`, `enemy-bogwraith` (schwebend) | Idle, Walk, Attack_A, Hit, Death |
| `nexo-relic-v1` | 2: root (Sockel), spin | `item-crystal`, `item-amulet`, `item-artifact` | Spin (Loop, 2 s) |

- Fauna: Kategorie `fauna`, ≤ 3k Tris / ≤ 300 KB, Socket `socket_head`.
- Gegner: Kategorie `creature`, ≤ 8k Tris / ≤ 600 KB, Sockets `socket_head`, `socket_hand_r`.
- Rüstung und Verbrauchsgüter (`item-helmet`, `-chestplate`, `-gauntlets`, `-boots`, `-shield`, `-potion`, `-food`, `-scroll`): Kategorie `item`, **ohne Rig** (statisch), ≤ 1.5k Tris / ≤ 150 KB. Jedes Item hat einen Node `socket_attach`; dieser Punkt wird auf den Avatar-Socket bzw. -Bone gelegt. Slot-Hinweise stehen in `models.json` und als glTF-Node-Extras: `slot` (head, torso, hands, boots, offhand, consumable, relic), `attachSocket` (z. B. `socket_head`, `socket_hand_r`, `socket_hand_l`) oder `attachBone` (`chest`, `foot_r`), `mirrorFor` (Handschuh/Stiefel einmal modelliert, für die linke Seite spiegeln).
- Relikte sind Items mit `nexo-relic-v1`-Rig, damit `Spin` als Skin-Animation läuft (rigless Modelle dürfen keine Clips haben).

### Noch offen (nicht automatisierbar bzw. nicht erledigt)

- Artist-Qualität: Retopo, UV-Layout, Texturen (normal/ORM), saubere Deformations-Loops, Gewichte – die Platzhalter haben nur Basisfarben.
- LOD1/LOD2, `KHR_materials_variants` für Skins, Animationen `Attack`/`Hit`/`Death` für den Avatar.
- FPS-/Speicher-Messungen auf echten Geräten und menschliches Review der Silhouetten.

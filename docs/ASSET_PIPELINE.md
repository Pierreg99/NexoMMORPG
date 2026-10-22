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

Alle zehn GLBs in `assets/models/` werden **prozedural** von Blender erzeugt. Das sind stilisierte Low-Poly-Platzhalter (Blockout-Qualität, ~1.6–2.5k Tris), **keine** Artist-Assets. Sie erfüllen aber das technische Gate: echtes GLB, Skin + Joints, eingebettete PBR-Materialien, Y-up/Meter, benannte Animations-Clips, Khronos-Validator ohne Fehler, Three.js `GLTFLoader` lädt.

| Teil | Datei |
|---|---|
| Modell-/Rig-Definition (Bones, Clips, Slots, Limits) | `tools/blender/models.json` |
| Blender-Generator (bpy) | `tools/blender/build_models.py` |
| Build + Validierung in einem Schritt | `tools/build_models.sh` |
| Validator (Khronos glTF Validator + Vertragsprüfung) | `tools/validate/validate-models.mjs` |
| Headless-Viewer-Test (Chrome, GLTFLoader, keine Konsolenfehler) | `tools/validate/viewer-smoke.mjs` |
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
- Rigs: `nexo-humanoid-v1` (20 Bones), `nexo-dragon-v1` (28 Bones), `nexo-phoenix-v1` (21 Bones). Bone-Namen siehe `tools/blender/models.json`.

### Noch offen (nicht automatisierbar bzw. nicht erledigt)

- Artist-Qualität: Retopo, UV-Layout, Texturen (normal/ORM), saubere Deformations-Loops, Gewichte – die Platzhalter haben nur Basisfarben.
- LOD1/LOD2, `KHR_materials_variants` für Skins, Animationen `Attack`/`Hit`/`Death` für den Avatar.
- FPS-/Speicher-Messungen auf echten Geräten und menschliches Review der Silhouetten.

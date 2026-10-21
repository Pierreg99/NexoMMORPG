# 🎨 Game-ready 3D-Pipeline: GLB / glTF 2.0

## Vom Design zur Runtime

```mermaid
flowchart LR
  A["Concept / Turnaround"] --> B["Blender: Blockout"]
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

Ein generiertes **Bild allein ist keine 3D-Datei**, und ein Mesh allein noch kein **animierbares GLB**.

**Spezifikation & Viewer:** [Khronos glTF Registry](https://registry.khronos.org/glTF/) · [Three.js GLTFLoader](https://threejs.org/docs/pages/GLTFLoader.html).

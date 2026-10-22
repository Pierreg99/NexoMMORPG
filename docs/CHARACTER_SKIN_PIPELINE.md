# NexoMMORPG – erstes Full-/Mini-3D-Produktionsbatch

## Batch- und Rig-Vertrag

[12er-Batch](../data/character-production-batch-01.json) · [JSON Schema](../schemas/character-batch-v1.schema.json) · [Skin-Quellkatalog](../data/character-skins-v1.json)

`stage` ist `concept-only`, `modelled-pilot` oder `production-approved`. Beim Stand vom 22.10.2026 steht nur **Nexus Scout** als `modelled-pilot`, alle elf weiteren Full-/Mini-Paare stehen als `concept-only` im ersten Batch. Das ist eine explizite Produktions- und QA-Planung, keine versteckte Behauptung zusätzlicher 3D-Modelle.

### Minimale Animationsschnittstelle

Skelett-Bindpose Y-up in Metern; Mesh + Skin und saubere Bone-Referenzen. Clips: **`Idle`, `Walk`, `Run`** mit reproduzierbaren Namen. Mini ist keine einfache Skalierung des Full-Modells: eigener Chibi-Kopf-/Torso-/Bein-Schnitt mit gleichbleibender Charakteridentität. Modularisierung: Körper, Gesicht, Haar, Cape, Oberbekleidung, Handschuhe, Schuhe, Accessoire und Materialien als editierbare Komponenten – GLB-Export darf Teile zu draw-call-sparenden Batches zusammenfassen. Keine exakten Kopien anderer Franchise-Figuren.

### Pilot-Budgets – Hypothesen, nicht gemessene Werte

| Gate | Full | Mini |
|---|---:|---:|
| Dreiecke LOD0 | bis 12.000 | bis 8.000 |
| Rig-Joints | bis 65 | bis 50 |
| GLB-Dateigröße | 3 MiB | 2 MiB |
| Texturen | maximal 2× 1024² | maximal 1× 1024² |
| LOD1 / LOD2 Ziel | ca. 50 % / 20 % | ca. 50 % / 20 % |

In einer festgelegten Auralis-Szene auf dem **GTX-1060-6-GB-PC** 60 FPS als Ziel und auf Android-Mittelklasse **30 FPS stabil** als Ziel testen; keine Erfolgsaussage ohne Messungen. Die bestehenden Pilot-GLBs haben zehn Materialien; Draw Calls später reduzieren.

### Gates bis zum ersten validierten Skin-Paar

1. Konzept/Front-Back-Turnaround + Provenienz und ID nachgewiesen.
2. Eigene Full-/Mini-Geometrie und editierbare Blender-Quelle erstellen; eigene UV-Layouts, PBR-Materialien, korrekte Bone-Weights.
3. In A-/Bindpose, Idle, Walk, Run und Sprintübergang ohne Selbstüberschneidung vorführen.
4. GLB exportieren, Strukturtest und offiziellen Khronos-Validator laufen lassen (Ziel E0, Warnungen explizit prüfen).
5. Realer `GLTFLoader`-/`AnimationMixer`-Screenshot und 2-Minuten-Android-/Desktop-Szenentest; Frametimes, FPS, VRAM dokumentieren.
6. Artist/IP-Review + QA-Daten `pass` setzen, **erst dann** `production-approved`.

**Aufwand nur als Planungsannahme:** Rig-/Template-Härtung 40–80 Stunden, je fertig wiederverwendbarem Full-/Mini-Paar 10–25 Stunden bei modularer Wiederverwendung plus Review/Korrektur; 12-Paar-Pilot also grob 120–300 Stunden nach Template-Freigabe. Erst echte Zeitmessungen im ersten Batch legitimieren eine Hochrechnung auf 100 Paare.

**Sequenz der nächsten PRs:** Runner- und Metadaten-/Khronos-Tests → visueller Browser-GLB-Smoke mit WebGL2 → Blender Rig-/Deformationsabnahme für Nexus Scout → weitere zwei Full-/Mini-GLB-Paare → 12er-Batch → Serienproduktion. CI nie blind übergehen.

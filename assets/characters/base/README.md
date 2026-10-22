# Technische GLB-Testmodelle – NexoMMORPG

**Hier liegen zwei binäre glTF-2.0-Blockouts**, keine 100 individuell modellierten Charaktere.

- `nexo-humanoid-v1-blockout.glb` – primitive humanoide Boxen, einfache 7-Joint-Hierarchie und drei Clipliste-Namen.
- `nexo-mini-v1-blockout.glb` – entsprechend vereinfachtes Mini-/Chibi-Blockout.

`node scripts/generate-blockout-glb.mjs` reproduziert beide Dateien, `node scripts/check-skin-factory.mjs` prüft ihre Containerstruktur. **Nicht belegt:** echte Wiedergabe in GLTFLoader/Blender, korrekte Skin-Deformation, Validator, mobile FPS oder Game-ready-Qualität. Der aktuelle Offline-WebGL-Client importiert diese Dateien noch nicht.

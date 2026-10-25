# Interface fonts

Both fonts are licensed under the SIL Open Font License 1.1 (license texts beside them).
Downloaded on 2026-10-25 from the Google Fonts repository.

| File | Source | SHA256 |
| --- | --- | --- |
| `Exo2-Variable.ttf` | https://github.com/google/fonts/blob/main/ofl/exo2/Exo2%5Bwght%5D.ttf | `205a448676a2586f9c57c25f3d5c58ca8db7e6cf5edf7506783a010c6fe2bfb5` |
| `Orbitron-Variable.ttf` | https://github.com/google/fonts/blob/main/ofl/orbitron/Orbitron%5Bwght%5D.ttf | `f42db2dd16e642258e35782916eceb1dcdbea06fb958d77ad71dc5963587e8fd` |

Exo 2 sets body text and numbers in the HUD and menus; Orbitron sets titles. "Orbitron" is a
Reserved Font Name, so a modified version must be renamed. Symbols missing from both fall back
to the engine font. `scripts/prepare-godot-assets.py` stages them into `godot/Assets/Fonts`.

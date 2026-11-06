# Asset Inventory Prompt

Erstelle eine vollständige Asset-Landkarte auf Basis vorhandener Repository-Daten.

## Asset-Klassen

- Regionen und Biome
- Gelände, Vegetation und Set-Dressing
- Avatare, Klassen, Fähigkeiten und Effekte
- Drachen, Wächter, Tiere und Feen
- Gegner, Affixe, Rudel und Bosse
- Waffen, Rüstungen, Materialien und Skins
- Fahrzeuge und Flugzeuge
- NPCs, Händler, Questgeber und Anker
- Portale, Tore und Weltverbindungen
- UI, HUD und Fotomodus

## Eintragsformat

```json
{
  "id": "auralis_basin",
  "type": "region",
  "clients": ["godot", "web", "unity", "unreal"],
  "source_assets": [],
  "dependencies": [],
  "interactions": [],
  "constraints": [],
  "status": "existing"
}
```

## Regeln

- Keine doppelten IDs.
- Kein Asset ohne Verwendung oder Abhängigkeit.
- Keine erfundenen Texturen, Modelle oder Animationen.
- Mobile-kritische Assets brauchen ein reduziertes Profil.
- Jede Region verknüpft Vegetation, Kreatur, NPC, Loot und Reiseziel.

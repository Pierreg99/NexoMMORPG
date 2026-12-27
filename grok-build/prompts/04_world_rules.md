# World Rules Prompt

Definiere konsistente Regeln für Regionen, Biome, Spawns, Reisen und Umgebung.

## Regionale Regeln

Für jede Region definiere:

- Biom und Klimazone
- Tag-Nacht-Zyklus
- Wetterzustände
- Gefahrenstufe und empfohlene Spielerstufe
- Spawn-Dichte und Patrouillen-Routen
- sichere Zonen und Gefahrenzonen
- Schnellreise-Anker
- Portal- oder Grenzübergänge

## Spawn-Regeln

```json
{
  "region": "auralis_basin",
  "spawn_group": "forest_patrol",
  "creatures": ["shardling", "forest_runner"],
  "density": "medium",
  "respawn_seconds": 180,
  "level_range": [1, 8],
  "conditions": ["player_level>=1", "distance_from_settlement>150m"]
}
```

## Grenz- und Portalregeln

- Benachbarte Regionen teilen eine definierte Übergangszone.
- Tore verbinden bevorzugt Weltschichten statt benachbarte offene Regionen.
- Jedes Portal braucht Zielregion, Rückkehrregel, Freischaltbedingung und Ankunftspunkt.
- Der Spieler darf nach dem Transfer nicht in Gefahr oder in einer Wand spawnen.

## Umweltreaktionen

- Regen erhöht Rutschigkeit und reduziert Sichtweite.
- Sturm beeinflusst Flug- und Drachensteuerung.
- Nacht erhöht die Aktivität nachtaktiver Kreaturen.
- Lava-Zonen verursachen Umgebungsschaden.
- Feenkreise bieten eine klar begrenzte Erholungs- oder Bewegungsboni-Interaktion.

## Performance

- Mobile-Profil darf keine unnötigen Partikel, Zusatzlichter oder hohen Detailstufen erzwingen.
- Vegetation muss Streaming- und LOD-Regeln folgen.
- Kollision ist im begehbaren Bereich verpflichtend, außer für dekorative Objekte.

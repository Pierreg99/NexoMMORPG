# Asset Relationship Prompt

Erweitere den Asset-Beziehungsgraph zu einem konsistenten Weltmodell.

## Beziehungstypen

- `located_in`: Asset befindet sich in Region oder Welt
- `spawns_with`: Asset erscheint gemeinsam mit anderem Asset
- `drops`: Gegner oder Objekt gibt Item
- `requires`: Interaktion oder Fortschritt benötigt Asset
- `unlocks`: Asset schaltet anderes Asset frei
- `trades_for`: NPC tauscht Asset gegen anderes Asset
- `belongs_to_class`: Item oder Fähigkeit gehört zu Heldklasse
- `habitat_of`: Region oder Biom ist Lebensraum einer Kreatur
- `predator_of`: Kreatur greift andere Kreatur an
- `companion_of`: Kreatur oder NPC begleitet Spieler
- `mountable_by`: Kreatur oder Fahrzeug kann vom Spieler genutzt werden
- `quest_reward`: Item oder Fähigkeit ist Questbelohnung
- `portal_to`: Tor verbindet Regionen oder Weltschichten

## Beispiel

```json
{
  "from": "auralis_basin",
  "relation": "habitat_of",
  "to": "fox",
  "weight": 0.8,
  "conditions": ["day_or_night", "outside_settlement"],
  "effects": ["wander", "flee_when_attacked"]
}
```

## Mindestanforderungen

- Jede Region braucht Vegetation, Kreaturen, NPC, Loot, Questziel und Reiseverbindung.
- Jede Kreatur braucht Lebensraum, Verhalten, Loot oder Interaktion und Spielerreaktion.
- Jedes Item braucht Herkunft, Verwendung, Seltenheit und Quest- oder Handelsbezug.

## Verboten

- Zirkuläre Quest-Freischaltungen ohne Startpunkt.
- Loot ohne Quelle.
- Bosse ohne Region, Belohnung und Wiederkehrregel.
- Reittiere ohne Mount-Interaktion.
- Händler ohne kaufbares oder verkaufbares Item.

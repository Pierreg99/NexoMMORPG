# Quest and Loot Prompt

Entwerfe Questketten, Belohnungen und Loot-Systeme, die an vorhandene Assets gebunden sind.

## Questschema

```json
{
  "id": "auralis_nexus_shards",
  "region": "auralis_basin",
  "giver": "neralyth",
  "type": "main",
  "prerequisites": [],
  "objectives": [
    {
      "id": "collect_nexus_shards",
      "target": "nexus_shard",
      "amount": 3,
      "interaction": "player_collect_item"
    }
  ],
  "rewards": [
    {"type": "essence", "amount": 25},
    {"type": "item", "id": "starter_charm", "once": true}
  ],
  "repeatable": false,
  "journal_text": "Sammle drei Nexus-Splitter für Neralyth."
}
```

## Quest-Typen

- Hauptquest
- Regionsquest
- Erkundungsquest
- Sammelquest
- Jagdquest
- Handelsquest
- Begleitquest
- Bossquest
- Wiederholbare Tagesquest

## Loot-Regeln

- Jeder Drop braucht Quelle, Wahrscheinlichkeit, Seltenheit und Verwendung.
- Boss-Loot braucht mindestens ein einzigartiges oder seltenes Item.
- Materialien brauchen Herstellung, Verbesserung, Quest oder Handel.
- Waffen und Rüstungen brauchen Klassen- oder Stufenbeschränkungen.
- Einmalige Belohnungen dürfen nicht doppelt vergeben werden.

## Balance

- Belohnungen müssen zum Aufwand passen.
- Essenz-Belohnungen dürfen bestehende Kampagnenfortschritte nicht brechen.
- Kein Loot ersetzt fehlende Kernmechaniken.
- Jede neue Belohnung braucht einen dokumentierten Verwendungszweck.

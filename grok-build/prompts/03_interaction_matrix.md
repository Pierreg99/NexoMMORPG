# Interaction Matrix Prompt

Erstelle und erweitere eine testbare Interaktionsmatrix.

## Akteure

- Spieler
- NPC, Händler, Questgeber
- Kreatur, Gegner, Boss
- Drache, Reittier, Fahrzeug
- Item, Truhe, Portal, Anker
- Feenkreis und Umgebung

## Interaktionsschema

```json
{
  "id": "player_tame_resting_dragon",
  "actor": "player",
  "target": "resting_dragon",
  "trigger": "interact_key",
  "requirements": ["dragon_lure", "rune_harness_or_soul_seal"],
  "conditions": ["dragon_state=resting", "player_not_in_combat"],
  "effects": ["dragon_becomes_mount", "unlock_call_action"],
  "cooldown_seconds": 0,
  "failure": "show_missing_requirement",
  "clients": ["godot", "unity", "unreal"],
  "priority": "high"
}
```

## Pflicht-Interaktionen

- Spieler ↔ NPC: Dialog, Quest annehmen, Quest abgeben, Handel.
- Spieler ↔ Item: Aufheben, Ausrüsten, Verwenden, Kombinieren, Verkaufen.
- Spieler ↔ Kreatur: Beobachten, Angreifen, Beruhigen, Zähmen, Reiten.
- Spieler ↔ Drache: Ködern, Zähmen, Rufen, Besteigen, Steuern, Kämpfen.
- Spieler ↔ Fahrzeug: Rufen, Einsteigen, Fahren, Verlassen, Bordwaffe verwenden.
- Spieler ↔ Portal: Erkunden, Freischalten, Reisen, Rückkehr.
- Spieler ↔ Truhe: Öffnen, Loot erhalten, einmalige Belohnung markieren.
- Kreatur ↔ Kreatur: Rudelbildung, Flucht, Jagd, Aggro, Schutzverhalten.
- Gegner ↔ Umgebung: Patrouille, Rückzug, Verstärkung, Wetterreaktion.
- Item ↔ Klasse: Ausrüstbarkeit, Boni, Einschränkungen, visuelle Zuordnung.

## Zustandsregeln

Jede Interaktion braucht Zustand vor und nach der Ausführung.

```text
before: dragon_state=resting
action: player_tame_resting_dragon
after: dragon_state=owned_mount
```

## Fehlerfälle

- Fehlende Voraussetzung: klare UI-Meldung.
- Falscher Zustand: Interaktion deaktivieren oder Hinweis zeigen.
- Cooldown aktiv: verbleibende Zeit anzeigen.
- Ziel nicht verfügbar: Interaktion abbrechen.
- Speicherstand inkompatibel: sichere Fallback-Regel.

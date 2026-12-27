# Grok Build Prompt Bundle

Strukturiertes Prompt-Bundle für Grok oder vergleichbare Build-Agenten.

## Inhalt

- `PROMPT_MASTER.md`: zentrale Arbeitsanweisung
- `prompts/`: sieben Spezifikationen für Inventar, Beziehungen, Interaktionen, Welt, Quests, Tasks und Validierung
- `data/`: maschinenlesbare JSON-Graphen und Manifest
- `tools/make_prompt_bundle.py`: erzeugt das ZIP-Bundle

## ZIP erzeugen

```bash
python3 grok-build/tools/make_prompt_bundle.py
```

Ergebnis:

```text
NexoMMORPG_Grok_Prompt_Bundle.zip
```

## Verwendung

1. ZIP entpacken.
2. `PROMPT_MASTER.md` als Projektkontext geben.
3. JSON-Dateien als Datenquelle bereitstellen.
4. Mit `prompts/06_grok_build_tasks.md` starten.

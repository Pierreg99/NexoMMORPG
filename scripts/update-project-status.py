#!/usr/bin/env python3
"""Keep README catalog counts current without converting source checks into engine claims."""
import argparse
import json
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
START='<!-- NEXO_STATUS:START -->'
END='<!-- NEXO_STATUS:END -->'

def render():
 data=ROOT/'unreal/Content/Data'
 def rows(file,key):return json.loads((data/file).read_text(encoding='utf-8'))[key]
 worlds=rows('worlds.json','worlds');models=rows('models.json','models')
 skins=rows('skins.json','skins');skills=rows('abilities.json','abilities')
 avatars=sum(m['category']=='avatar' for m in models)
 items=sum(m['category']=='item' for m in models)
 return '\n'.join([
  START,
  '| Unreal-Migrationsdaten | Aktueller Umfang |',
  '|---|---|',
  f'| Weltdefinitionen | **{len(worlds)}**, einschließlich Hyper Dimension, Quantum Realms, Devil Haze Sky und Endworld |',
  f'| Modellquellen für den Import | **{len(models)} GLBs**, darunter **{avatars} Spieler-Modelle** und **{items} Items** |',
  f'| Kosmetische Farbpresets | **{len(skins)}** für vorhandene Full-/Mini-Geometrie; keine {len(skins)*2} individuell modellierten Outfits |',
  f'| Fähigkeitsdefinitionen | **{len(skills)}** mit Dauer, Farbe und Abklingzeit |',
  '| Unreal-Editor, Packaging und Mehrclient-Lauf | **Noch nicht nachgewiesen**; siehe [Migrations-Prüfstand](docs/qa/UNREAL_MIGRATION.md) |',
  END,
 ])

def main():
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--check',action='store_true');args=parser.parse_args()
 path=ROOT/'README.md';old=path.read_text(encoding='utf-8')
 if old.count(START)!=1 or old.count(END)!=1:raise SystemExit('README must contain exactly one NEXO_STATUS marker pair')
 start=old.index(START);end=old.index(END)+len(END)
 updated=old[:start]+render()+old[end:]
 if args.check:
  if updated!=old:raise SystemExit('README status is stale: run python3 scripts/update-project-status.py')
  print('README status matches the committed migration catalogs; no engine test inferred.')
 else:
  path.write_text(updated,encoding='utf-8');print('README migration counts updated.')

if __name__=='__main__':main()

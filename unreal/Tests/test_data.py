"""Validate actual migration data and exported binary files; no claim of an Unreal build."""
import hashlib
import json
import sys
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DATA=ROOT/'unreal/Content/Data'
REQUIRE_PREPARED='--require-prepared' in sys.argv
if REQUIRE_PREPARED:sys.argv.remove('--require-prepared')

class MigrationData(unittest.TestCase):
 def test_worlds(self):
  rows=json.loads((DATA/'worlds.json').read_text())['worlds']
  self.assertEqual(len(rows),12);self.assertEqual(len({r['id'] for r in rows}),12)
  self.assertEqual({r['name'] for r in rows[-4:]},{'Hyper Dimension','Quantum Realms','Devil Haze Sky','Endworld'})
  ids={m['id'] for m in json.loads((DATA/'models.json').read_text())['models']}
  for r in rows:
   self.assertIn(r['dragon'],ids);self.assertTrue(0<=r['biome']<=10)
   self.assertTrue((ROOT/'assets/textures/physical'/(r['ground']+'-diff.jpg')).is_file())
 def test_models(self):
  rows=json.loads((DATA/'models.json').read_text())['models']
  catalog=json.loads((ROOT/'assets/models/catalog.json').read_text())['assets']
  pilots=json.loads((ROOT/'data/character-pilot-models.json').read_text())['assets']
  self.assertEqual({m['id'] for m in rows},{m['id'] for m in catalog+pilots})
  self.assertEqual(len({m['package'] for m in rows}),len(rows))
  for m in rows:self.assertEqual(hashlib.sha256((ROOT/m['source']).read_bytes()).hexdigest(),m['sha256'])
 def test_skin_scope(self):
  data=json.loads((DATA/'skins.json').read_text());self.assertIn('palette',data['scope'])
  self.assertEqual(len(data['skins']),100);self.assertEqual(len({s['id'] for s in data['skins']}),100)
  for s in data['skins']:
   self.assertEqual(set(s['palette']),{'primary','secondary','trim','emissive'})
   for c in s['palette'].values():self.assertRegex(c,r'^#[a-fA-F0-9]{6}$')
 def test_abilities(self):
  rows=json.loads((DATA/'abilities.json').read_text())['abilities']
  self.assertEqual(len(rows),9);self.assertEqual({s['mode'] for s in rows},set(range(9)))
  for s in rows:self.assertGreater(s['cooldown'],s['duration']);self.assertGreater(s['duration'],0)
 def test_worldscale(self):
  data=json.loads((DATA/'worldscale.json').read_text())
  worlds=[r['id'] for r in json.loads((DATA/'worlds.json').read_text())['worlds']]
  self.assertEqual(set(data['kits']),set(worlds))
  kinds={'grass','fern','flower','shrub','broadleaf','conifer','dead','palm','cactus','reeds','mushroom','crystal','spike','columns','log','coral','pebble','boulder'}
  self.assertTrue(set(data['solidKinds'])|set(data['smallKinds'])<=kinds)
  self.assertEqual(data['densityByProfile'],sorted(data['densityByProfile']));self.assertEqual(data['densityByProfile'][-1],1.0)
  models={m['id'] for m in json.loads((DATA/'models.json').read_text())['models']}
  for world,entries in data['kits'].items():
   self.assertGreaterEqual(len({e['kind'] for e in entries}),5,world)
   for e in entries:
    self.assertIn(e['kind'],kinds);self.assertGreater(e['count'],0);self.assertIn(e.get('water','land'),{'land','shore','under'})
    for c in e.get('colors',[])+([e['glow']] if 'glow' in e else []):self.assertRegex(c,r'^(accent|#[0-9a-f]{6})$')
  for kind,values in data['rangesMetres'].items():self.assertIn(kind,kinds);self.assertEqual(len(values),3)
  patrol=data['patrol']
  self.assertEqual(len(patrol['countByRegion']),12);self.assertLessEqual(max(patrol['countByRegion']),len(patrol['homes']))
  for k in patrol['kinds']:self.assertIn(k['model'],models)
  # Patrol territories keep their distance from camp, anchors and portal (metres).
  anchors=[c['at'] for c in data['clearings'] if c['id'].startswith('anchor') or c['id'] in ('portal',)]
  for home in patrol['homes']:
   self.assertGreaterEqual(((home[0]-data['camp'][0])**2+(home[1]-data['camp'][1])**2)**.5,11)
   for a in anchors:self.assertGreaterEqual(((home[0]-a[0])**2+(home[1]-a[1])**2)**.5,11)
  # The same constants are compiled into NexoRules.h and godot/scripts/world_rules.gd.
  xp=data['experience'];self.assertEqual((xp['maxLevel'],xp['firstStep'],xp['stepIncrease'],xp['healthPerLevel'],xp['patrolBase'],xp['patrolPerRegion'],xp['guardian'],xp['boss']),(30,80,40,8,20,6,60,250))
  self.assertEqual(patrol['countByRegion'],[3]*4+[4]*4+[5]*4)
  self.assertEqual((patrol['baseHealth'],patrol['healthPerRegion'],patrol['baseDamage'],patrol['damagePerRegion']),(40,12,6,1))
 def test_prepared_fbx_if_present(self):
  records=list((ROOT/'unreal/SourceAssets').glob('*/asset.json'))
  if not records and not REQUIRE_PREPARED:self.skipTest('Prepared FBX sources absent; asset conversion not checked')
  if REQUIRE_PREPARED:
   expected={m['name'] for m in json.loads((DATA/'models.json').read_text())['models']}
   self.assertEqual({p.parent.name for p in records},expected)
  for file in records:
   m=json.loads(file.read_text());self.assertEqual(set(m['animations']),set(m['clips']))
   self.assertEqual(m['sourceSha256'],hashlib.sha256((ROOT/m['source']).read_bytes()).hexdigest())
   self.assertEqual(m['animationFps'],30)
   for rel in [m['mesh'],*m['animations'].values()]:
    p=ROOT/'unreal/SourceAssets'/rel
    self.assertTrue(p.resolve().is_relative_to((ROOT/'unreal/SourceAssets').resolve()))
    self.assertTrue(p.read_bytes().startswith(b'Kaydara FBX Binary  \x00\x1a\x00'),p)

   for material in m['materials']:
    for key in ['baseMap','normalMap','ormMap']:
     if material[key]:self.assertTrue((ROOT/'unreal/SourceAssets'/material[key]).is_file())

if __name__=='__main__':unittest.main(verbosity=2)

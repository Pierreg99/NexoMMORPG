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

 # Catalogs added by the Godot hyperfuture modules; each is skipped until its file exists.
 def optional(self,name):
  path=DATA/name
  if not path.is_file():self.skipTest(name+' absent')
  data=json.loads(path.read_text());self.assertEqual(data.get('version'),1,name);return data
 def keys(self,row,required,label):
  missing=set(required)-set(row);self.assertFalse(missing,label+' missing '+str(sorted(missing)))
 def test_vehicles_if_present(self):
  data=self.optional('vehicles.json')
  rows=data['vehicles'];self.assertGreaterEqual(len(rows),1);self.assertEqual(len({r['id'] for r in rows}),len(rows))
  for r in rows:
   self.keys(r,['id','name','class','length','width','height','hoverHeight','mass','maxSpeed','boostFactor','acceleration','turnRate','grip','paint','accent','glow','seats','boostSeconds','boostRecharge'],r.get('id','vehicle'))
   for k in ['length','width','height','hoverHeight','mass','maxSpeed','acceleration','turnRate','boostSeconds','boostRecharge']:self.assertGreater(r[k],0,r['id']+' '+k)
   self.assertGreaterEqual(r['boostFactor'],1);self.assertGreaterEqual(r['seats'],1)
   for k in ['paint','accent','glow']:self.assertRegex(r[k],r'^#[0-9a-fA-F]{6}$')
  self.keys(data['parking'],['perRegion','clearance','minDistanceFromCamp'],'parking')
 def test_superpowers_if_present(self):
  data=self.optional('superpowers.json')
  self.keys(data['eye'],['duration','cooldown','range','energyPerSecond','rechargePerSecond'],'eye')
  self.keys(data['traversal'],['doubleJump','airDash','glideFall','glideSpeed','flightSpeed'],'traversal')
  self.keys(data['overdrive'],['chargePerDamage','chargePerKill','max'],'overdrive')
  self.assertGreater(data['overdrive']['max'],0);self.assertGreaterEqual(len(data['ultimates']),1)
  for u in data['ultimates']:
   self.keys(u,['id','name','cost','radius','duration','damage','color','text'],u.get('id','ultimate'))
   self.assertLessEqual(u['cost'],data['overdrive']['max'],u['id'])
 def test_dragons_if_present(self):
  data=self.optional('dragons.json')
  self.assertGreaterEqual(len(data['species']),1)
  for s in data['species']:
   self.keys(s,['id','name','element','breath','scale','flightSpeed','cruiseAltitude'],s.get('id','species'))
   if 'look' in s:
    self.keys(s['look'],['hide','belly','membrane','ember'],s['id'])
    for k in ['hide','belly','membrane']:self.assertRegex(s['look'][k],r'^#[0-9a-fA-F]{6}$')
  self.assertEqual(len(data['flights']['perRegion']),12)
  for n in data['flights']['perRegion']:self.assertIsInstance(n,int);self.assertGreaterEqual(n,0)
  self.keys(data['tyrant'],['scale','healthBase','healthPerRegion','breathDamage','slamDamage','biteDamage','enrageBelow','rewardGold','rewardXp'],'tyrant')
  self.assertTrue(0<data['tyrant']['enrageBelow']<1)
  self.keys(data['riding'],['speed','boost','climb','ceiling'],'riding')
 def test_dungeons_if_present(self):
  data=self.optional('dungeons.json')
  abilities=data['abilities'];self.assertEqual(set(abilities),{'prismenstrahl','meteorhagel','singularitaet','zeitbruch','echos'})
  self.assertEqual(len(data['gods']),4);self.assertEqual(len({g['id'] for g in data['gods']}),4)
  for g in data['gods']:
   self.keys(g,['id','name','title','core','halo','mask','signature'],g.get('id','god'));self.assertIn(g['signature'],abilities)
   for k in ['core','halo','mask']+[k for k in ['armor','trim','robe','skin'] if k in g]:self.assertRegex(g[k],r'^#[0-9a-fA-F]{6}$')
  for k,row in abilities.items():self.keys(row,['name'],k)
  self.keys(data['god'],['healthBase','healthPerRegion','phaseTwoBelow','cadence','rewardGold','rewardGoldPerRegion','rewardXp'],'god')
  self.assertTrue(0<data['god']['phaseTwoBelow']<1)
  self.keys(data['hyperdragon'],['healthBase','healthPerRegion','damage','scale'],'hyperdragon')
  self.keys(data['waves'],['minions','escorts'],'waves');self.keys(data['arena'],['altitude','radius'],'arena')
  # NexoDungeons.h compiles the same defaults.
  self.assertEqual((data['arena']['altitude'],data['arena']['radius'],data['god']['healthBase'],data['god']['healthPerRegion']),(420.0,19.0,2400,320))
  self.assertEqual((abilities['prismenstrahl']['jumpClear'],abilities['meteorhagel']['count'],abilities['singularitaet']['pull']),(0.6,6,4.5))
 def test_heroes_if_present(self):
  data=self.optional('heroes.json')
  rows=data['classes'];ids=[c['id'] for c in rows]
  self.assertEqual(len(rows),18);self.assertEqual(len(set(ids)),18);self.assertEqual(sum(1 for c in rows if c['isNew']),8)
  kinds={'fortify','ability_echo','cooldown_on_kill','regen','riposte','lock_damage','kill_pulse','xp','stamina','low_health_damage','last_stand','kill_heal','ignite','ambush','radius','slow_on_hit','burn_melee'}
  for c in rows:
   self.keys(c,['id','name','role','motif','color','summary','stats','passive','skill'],c['id']);self.assertIn(c['role'],data['roles'])
   self.assertRegex(c['color'],r'^#[0-9a-fA-F]{6}$')
   self.keys(c['stats'],['health','damage','melee','ability','armor','speed','cooldown','stamina'],c['id'])
   for k,v in c['stats'].items():self.assertTrue(-.2<=v<=.3 if k=='armor' else .7<=v<=1.4,(c['id'],k,v))
   self.assertIn(c['passive']['kind'],kinds);self.keys(c['passive'],['name','kind','value','text'],c['id'])
   self.keys(c['skill'],['name','text','cooldown','fx','radius'],c['id']);self.assertTrue(0<=c['skill']['fx']<=8);self.assertGreater(c['skill']['cooldown'],4)
  # The ten former style ids keep their saves.
  for old in ['Guardian','Mage','Support','Artisan','Duelist','Healer','Tracker','Summoner','Collector','Scout']:self.assertIn(old,ids)
 def test_balance(self):
  import subprocess
  result=subprocess.run([sys.executable,str(ROOT/'scripts/balance.py'),'--quiet'],capture_output=True,text=True)
  self.assertEqual(result.returncode,0,result.stdout)
 def test_story_if_present(self):
  data=self.optional('story.json')
  worlds={r['id'] for r in json.loads((DATA/'worlds.json').read_text())['worlds']}
  self.assertGreaterEqual(len(data['chapters']),1)
  for c in data['chapters']:
   self.keys(c,['world','chapter','title','intro','outro'],str(c.get('world')));self.assertIn(c['world'],worlds)
  npcs={n['id'] for n in data['npcs']}
  for n in data['npcs']:self.keys(n,['id','name','lines'],n.get('id','npc'))
  for q in data['sideQuests']:
   self.keys(q,['id','world','title','giver','steps','reward'],q.get('id','quest'));self.assertIn(q['world'],worlds)
   self.assertGreaterEqual(len(q['steps']),1)
   for step in q['steps']:self.keys(step,['kind','text'],q['id'])
   self.keys(q['reward'],['gold','xp','item'],q['id'])
   if npcs:self.assertIn(q['giver'],npcs,q['id'])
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

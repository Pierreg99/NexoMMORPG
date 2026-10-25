"""Regenerate both original Scout rigs with crafted armored geometry and embedded PBR."""
import os
import sys
import math
import json
import struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_models as bm
from character_geometry import armored_parts

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))

def preserve_pilot_contract(path, mini):
    """Keep the pilot's public clip order and root metadata after Blender export."""
    with open(path,'rb') as source: raw=source.read()
    old_size=struct.unpack_from('<I',raw,12)[0]
    body=json.loads(raw[20:20+old_size])
    order={'Idle':0,'Walk':1,'Run':2}
    body['animations'].sort(key=lambda clip:order[clip['name']])
    body['extras']={'conceptId':'chr-nexus-scout-001','mini':mini,'modelStatus':'3d-pilot-not-game-ready',
                    'geometry':'Original anatomical armored mesh, articulated fingers, forged belt and buckle, stitched mantle and photographic PBR'}
    encoded=json.dumps(body,separators=(',',':'),ensure_ascii=False).encode('utf-8')
    encoded+=b' '*((-len(encoded))%4)
    binary=raw[20+old_size:]
    with open(path,'wb') as target:
        target.write(struct.pack('<III',0x46546c67,2,20+len(encoded)+len(binary)))
        target.write(struct.pack('<II',len(encoded),0x4e4f534a));target.write(encoded);target.write(binary)

def build(mini=False):
    factor=.62 if mini else 1
    mid='nexus-scout-'+('mini' if mini else 'full')+'-v1'
    bm.reset_scene(mid,30)
    # Blender Z-up; glTF exporter converts to Y-up. Names preserve the 16-joint contract.
    definitions=[
        ('Hips',(0,0,.97),(0,0,1.15),None),('Spine',(0,0,1.15),(0,0,1.33),'Hips'),
        ('Chest',(0,0,1.33),(0,0,1.5),'Spine'),('Neck',(0,0,1.5),(0,0,1.59),'Chest'),
        ('Head',(0,0,1.67),(0,0,1.8),'Neck'),
        ('Shoulder_L',(-.19,0,1.41),(-.36,0,1.18),'Chest'),('Arm_L',(-.36,0,1.18),(-.55,0,.93),'Shoulder_L'),
        ('Hand_L',(-.55,0,.93),(-.57,0,.85),'Arm_L'),
        ('Shoulder_R',(.19,0,1.41),(.36,0,1.18),'Chest'),('Arm_R',(.36,0,1.18),(.55,0,.93),'Shoulder_R'),
        ('Hand_R',(.55,0,.93),(.57,0,.85),'Arm_R'),
        ('Leg_L',(-.10,0,.97),(-.10,0,.52),'Hips'),('Shin_L',(-.10,0,.52),(-.10,0,.09),'Leg_L'),
        ('Leg_R',(.10,0,.97),(.10,0,.52),'Hips'),('Shin_R',(.10,0,.52),(.10,0,.09),'Leg_R'),
        ('Cape',(0,-.14,1.41),(0,-.18,.9),'Chest')]
    arm=bm.build_armature(mid,definitions,factor)
    specs=[('steel armor','#427b77',.32,.85),('navy fabric','#26313a',.9,0),('gold trim','#b69b64',.3,.85),
           ('warm skin','#ba8d70',.7,0),('dark leather','#342a23',.8,0),('cyan glass','#75c4ce',.12,.05),
           ('graphite boots','#252a2b',.8,0),('smoked visor','#14252c',.18,.2),('cloud shirt fabric','#b1b5a7',.8,0),
           ('violet mantle fabric','#433f53',.9,0)]
    mats=[bm.make_material(n,c,rough=r,metal=m,double_sided='mantle' in n) for n,c,r,m in specs]
    palette=dict(zip(['armor','cloth','trim','skin','leather','glass','boots','visor','shirt','cape'],mats))
    mapping={'pelvis':'Hips','spine':'Spine','chest':'Chest','neck':'Neck','head':'Head','cape':'Cape'}
    for side,letter in [('l','L'),('r','R')]:
        mapping.update({f'shoulder_{side}':f'Shoulder_{letter}',f'upperarm_{side}':f'Shoulder_{letter}',
          f'lowerarm_{side}':f'Arm_{letter}',f'hand_{side}':f'Hand_{letter}',f'thigh_{side}':f'Leg_{letter}',
          f'calf_{side}':f'Shin_{letter}',f'foot_{side}':f'Shin_{letter}'})
    for part in armored_parts(bm.Part,palette,mapping,scale=factor,mini=mini):
        part.finish(arm)
    from species_overdrive import apply as species_overdrive
    species_overdrive({'id':'nexus-scout-'+('mini' if mini else 'full')+'-pilot'},arm,factor,mapping)
    arm['conceptId']='chr-nexus-scout-001';arm['mini']=mini
    arm['modelStatus']='3d-pilot-not-game-ready';arm['surfacePipeline']='embedded-photographic-PBR'
    animator=bm.Animator(arm,factor)
    def motion(amplitude):
        def pose(t):
            wave=math.sin(t*math.tau)
            return {'Leg_L':bm.R(amplitude*wave),'Leg_R':bm.R(-amplitude*wave),
                'Shin_L':bm.R(-max(0,-wave)*amplitude*.6),'Shin_R':bm.R(-max(0,wave)*amplitude*.6),
                'Shoulder_L':bm.R(-amplitude*wave*.65),'Shoulder_R':bm.R(amplitude*wave*.65),
                'Cape':bm.R(.04*math.sin(t*math.tau+.5)), 'Chest':bm.R(.018*wave)}
        return pose
    for name,frames,amplitude in [('Idle',72,.035),('Walk',30,.5),('Run',18,.8)]:
        animator.clip(name,frames,motion(amplitude),step=2)
    path=os.path.join(ROOT,'assets/characters/pilot',mid+'.glb')
    bm.export(path)
    preserve_pilot_contract(path,mini)
    print('[nexo] physical Scout '+path)

build(False)
build(True)

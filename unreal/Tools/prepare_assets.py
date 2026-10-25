"""Prepare deterministic Unreal data and real FBX/texture sources from the shipped GLBs.

python3 unreal/Tools/prepare_assets.py --data-only
blender --background --factory-startup --python-exit-code 1 --python unreal/Tools/prepare_assets.py -- [--only id,id]
Generated FBX/texture sources go to ignored unreal/SourceAssets; source GLBs stay authoritative.
"""
import argparse
import hashlib
import json
import math
import re
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / 'unreal'
DATA = PROJECT / 'Content/Data'
STAGING = PROJECT / 'SourceAssets'

def safe_name(value):
    return re.sub(r'[^A-Za-z0-9_]', '_', value)

def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n')

def load_glb(path):
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from('<III', raw)
    if magic != 0x46546c67 or version != 2 or length != len(raw):
        raise ValueError('Invalid GLB: '+str(path))
    size, kind = struct.unpack_from('<II',raw,12)
    if kind != 0x4e4f534a:
        raise ValueError('Missing JSON chunk')
    body = json.loads(raw[20:20+size])
    offset = 20+size
    bin_size, bin_kind = struct.unpack_from('<II',raw,offset)
    if bin_kind != 0x004e4942:
        raise ValueError('Missing BIN chunk')
    return body, raw[offset+8:offset+8+bin_size], hashlib.sha256(raw).hexdigest()

def data_records():
    catalog = json.loads((ROOT/'assets/models/catalog.json').read_text())['assets']
    pilots = json.loads((ROOT/'data/character-pilot-models.json').read_text())['assets']
    records=[]
    for item in catalog+pilots:
        body, _, sha = load_glb(ROOT/item['file'])
        name=safe_name(item['id'])
        skeletal=bool(body.get('skins'))
        records.append({
            'id':item['id'],'name':name,'source':item['file'],'sha256':sha,
            'category':item['category'],'skeletal':skeletal,
            'package':'/Game/Nexo/Models/'+name,
            'asset':('SK_' if skeletal else 'SM_')+name,
            'clips':[a['name'] for a in body.get('animations',[])],
            'materials':body.get('materials',[])
        })
    write_json(DATA/'models.json',{'schemaVersion':1,'models':records})
    skins=json.loads((ROOT/'data/character-skins-v1.json').read_text())['skins']
    write_json(DATA/'skins.json',{'schemaVersion':1,'scope':'100 runtime palette presets on the Full/Mini Scout meshes, not 200 individually modeled production outfits','skins':[
        {'id':s['id'],'name':s['name'],'palette':s['visual']['palette']} for s in skins]})
    # Native world coordinates and scale are independent of the SVG atlas.
    worlds=[
        ('auralis','Auralis Basin','Auralis',0,'brown_mud_02','#84988b','#58f4ec','neralyth','Nexus-Splitter bergen'),
        ('frostspire','Frostspire Peaks','Frostspire',1,'snow_02','#b7cbd2','#9fddff','cryovar','Das Frostsignal erneuern'),
        ('emberforge','Emberforge Range','Emberforge',2,'dark_rock_02','#77665f','#ff661e','pyrax','Die Schmiede entfachen'),
        ('tideglass','Tideglass Isles','Tideglass',3,'coast_sand_01','#a8ccd0','#44d6d3','neralyth','Gezeitenanker verbinden'),
        ('verdant','Verdant Canopy','Verdant',0,'brown_mud_02','#84988b','#8be37d','sylvara','Den Hain erwecken'),
        ('umbral','Umbral Mire','Umbral',5,'brown_mud_02','#6c7c7d','#be81dc','nocthyr','Irrlichter zurückführen'),
        ('sunscar','Sunscar Expanse','Sunscar',4,'coast_sand_01','#cfb58d','#f0c86c','voltaryn','Sturmsiegel sammeln'),
        ('celestial','Celestial Reaches','Celestial',6,'dark_rock_02','#8b8eaf','#b6a4ff','astraeon','Sternenpfade öffnen'),
        ('hyper-dimension','Hyper Dimension','HyperDimension',7,'dark_rock_02','#292344','#56f0e2','astraeon','Die gefaltete Dimension stabilisieren'),
        ('quantum-realms','Quantum Realms','QuantumRealms',8,'dark_rock_02','#15343e','#79eaff','voltaryn','Drei Quantenknoten synchronisieren'),
        ('devil-haze-sky','Devil Haze Sky','DevilHazeSky',9,'dark_rock_02','#48212d','#ff783e','pyrax','Den Himmelsriss versiegeln'),
        ('endworld','Endworld','Endworld',10,'dark_rock_02','#1c182b','#ffd69a','nocthyr','Den letzten Nexus zurückerobern')]
    write_json(DATA/'worlds.json',{'schemaVersion':1,'units':'metres in portable rules, centimetres in Unreal','worlds':[
        dict(zip(['id','name','map','biome','ground','fog','accent','dragon','objective'],w)) for w in worlds]})
    skills=[
        ('magmaForge','Magma Forge',0,1.4,6,'#ff5500'),('coralSurge','Coral Surge',1,1.6,6,'#00e5ff'),
        ('rimeBarrier','Rime Barrier',2,2,10,'#80f0ff'),('rootstriderCall','Rootstrider Call',3,1.8,8,'#66bb6a'),
        ('shadeStep','Shade Step',4,.9,4,'#cc66ff'),('starRift','Star Rift',5,1.5,8,'#4be9ef'),
        ('hyperFold','Hyper Fold',6,1.6,7,'#aa82ff'),('quantumEcho','Quantum Echo',7,1.8,7,'#79eaff'),
        ('devilNova','Devil Nova',8,1.7,9,'#ff783e')]
    write_json(DATA/'abilities.json',{'schemaVersion':1,'abilities':[dict(zip(['id','name','mode','duration','cooldown','color'],s)) for s in skills]})
    return records

def extract_images(body, binary):
    paths=[]
    for image in body.get('images',[]):
        if 'bufferView' not in image:
            raise ValueError('Only embedded images supported')
        view=body['bufferViews'][image['bufferView']]
        content=binary[view.get('byteOffset',0):view.get('byteOffset',0)+view['byteLength']]
        ext='.png' if image['mimeType']=='image/png' else '.jpg'
        rel='Textures/T_'+hashlib.sha256(content).hexdigest()[:24]+ext
        path=STAGING/rel;path.parent.mkdir(parents=True,exist_ok=True)
        if not path.exists():path.write_bytes(content)
        paths.append(rel)
    return paths

def export_model(item):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # Repository rigs are authored at 30 fps. Set this BEFORE GLB import so its
    # second-based key times land on their original integer frame boundaries.
    bpy.context.scene.render.fps=30
    body,binary,sha=load_glb(ROOT/item['source'])
    images=extract_images(body,binary)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/item['source']))
    arms=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
    shapes={p.custom_shape for a in arms for p in a.pose.bones if p.custom_shape}
    objects=[o for o in bpy.context.scene.objects if o.type in ('MESH','ARMATURE') and o not in shapes]
    for obj in bpy.context.scene.objects:obj.select_set(obj in objects)
    if not objects:raise ValueError('No actual mesh: '+item['id'])
    bpy.context.view_layer.objects.active=arms[0] if arms else objects[0]
    folder=STAGING/item['name'];folder.mkdir(parents=True,exist_ok=True)
    options=dict(use_selection=True,object_types={'MESH','ARMATURE'},add_leaf_bones=False,
        axis_forward='-Y',axis_up='Z',apply_unit_scale=True,use_mesh_modifiers=True,
        mesh_smooth_type='FACE',use_tspace=True,path_mode='STRIP',armature_nodetype='NULL')
    # Every export uses the same bind pose; animation-only files refer to that skeleton.
    for arm in arms:
        if arm.animation_data:
            arm.animation_data.action=None
            for track in list(arm.animation_data.nla_tracks):arm.animation_data.nla_tracks.remove(track)
        for bone in arm.pose.bones:
            bone.location=(0,0,0);bone.rotation_quaternion=(1,0,0,0);bone.rotation_euler=(0,0,0);bone.scale=(1,1,1)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(filepath=str(folder/'Mesh.fbx'),bake_anim=False,**options)
    actions={}
    for clip in item['clips']:
        action=next((a for a in bpy.data.actions if a.name==clip or a.name.startswith(clip+'_')),None)
        if action is None:raise ValueError('Missing imported action '+clip)
        if len(arms)!=1:raise ValueError('Expected one animated armature')
        arm=arms[0];ad=arm.animation_data_create();ad.action=action
        if hasattr(ad,'action_slot') and getattr(action,'slots',None):ad.action_slot=action.slots[0]
        bpy.context.scene.frame_start=math.floor(action.frame_range[0]+1e-4)
        bpy.context.scene.frame_end=math.ceil(action.frame_range[1]-1e-4)
        target='A_'+item['name']+'_'+safe_name(clip)
        animation_options={**options,'object_types':{'ARMATURE'}}
        bpy.ops.export_scene.fbx(filepath=str(folder/(target+'.fbx')),bake_anim=True,
            bake_anim_use_nla_strips=False,bake_anim_use_all_actions=False,bake_anim_simplify_factor=0.,**animation_options)
        actions[clip]=item['name']+'/'+target+'.fbx'
    textures=body.get('textures',[])
    materials=[]
    for index,material in enumerate(body.get('materials',[])):
        pbr=material.get('pbrMetallicRoughness',{})
        extensions=material.get('extensions',{})
        strength=extensions.get('KHR_materials_emissive_strength',{}).get('emissiveStrength',1)
        transmission=extensions.get('KHR_materials_transmission',{}).get('transmissionFactor',0)
        def map_path(info):
            return images[textures[info['index']]['source']] if info else None
        materials.append({'name':material.get('name','Material_'+str(index)),
            'asset':'MI_'+item['name']+'_'+str(index),'baseColor':pbr.get('baseColorFactor',[1,1,1,1]),
            'metallic':pbr.get('metallicFactor',1),'roughness':pbr.get('roughnessFactor',1),
            'emissive':[v*strength for v in material.get('emissiveFactor',[0,0,0])],
            'baseMap':map_path(pbr.get('baseColorTexture')),'normalMap':map_path(material.get('normalTexture')),
            'ormMap':map_path(pbr.get('metallicRoughnessTexture')),
            'normalScale':material.get('normalTexture',{}).get('scale',1),
            'transmission':transmission,'glass':transmission>0})
    result={**item,'mesh':item['name']+'/Mesh.fbx','animations':actions,'materials':materials,'sourceSha256':sha,'animationFps':30}
    write_json(folder/'asset.json',result)
    print('[nexo-unreal] prepared '+item['id']+'; '+str(len(actions))+' animation exports',flush=True)
    return result

def copy_landscape_sources():
    import shutil
    manifest=json.loads((ROOT/'assets/textures/physical/manifest.json').read_text())
    for name,asset in manifest['assets'].items():
        for channel,file in asset['files'].items():
            target=STAGING/'Landscape'/(name+'_'+channel+'.jpg');target.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(ROOT/file['path'],target)
    # Small technical defaults, not artwork. These ensure the Unreal master
    # shaders have valid textures with the correct color-space/sampler types.
    def solid_png(path, rgba):
        def chunk(kind, data):
            return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data)&0xffffffff)
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',1,1,8,6,0,0,0))+
            chunk(b'IDAT',zlib.compress(b'\x00'+bytes(rgba)))+chunk(b'IEND',b''))
    solid_png(STAGING/'Defaults/White.png',(255,255,255,255))
    solid_png(STAGING/'Defaults/Normal.png',(128,128,255,255))
    for texture in ['fir-needles-color.jpg','fir-needles-alpha.jpg','bark-color.jpg','bark-normal.jpg','bark-roughness.jpg']:
        shutil.copyfile(ROOT/'assets/textures/auralis'/texture,STAGING/'Landscape'/texture)

def main():
    argv=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ([] if '--python' in sys.argv else sys.argv[1:])
    parser=argparse.ArgumentParser();parser.add_argument('--data-only',action='store_true');parser.add_argument('--only',default='')
    args=parser.parse_args(argv);records=data_records()
    if args.data_only:
        print(f'Prepared 12 worlds, nine abilities, 100 palette presets and {len(records)} model records');return
    only=set(filter(None,args.only.split(',')))
    if only-set(r['id'] for r in records):raise ValueError('Unknown model IDs: '+str(only))
    for record in records:
        if not only or record['id'] in only:export_model(record)
    copy_landscape_sources()
    print('[nexo-unreal] all requested actual FBX sources exported; Unreal import still required',flush=True)

if __name__=='__main__':main()

"""Blender GLB -> prepared FBX -> Blender audit. This is not an Unreal import test.

blender --background --factory-startup --python-exit-code 1 --python unreal/Tests/fbx_roundtrip.py -- [--only ids]
"""
import argparse
import json
import math
import sys
import struct
from pathlib import Path
import bpy
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
STAGING=ROOT/'unreal/SourceAssets'

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps=30
def rest():
    for arm in [o for o in bpy.context.scene.objects if o.type=='ARMATURE']:
        if arm.animation_data:
            arm.animation_data.action=None
            for t in list(arm.animation_data.nla_tracks):arm.animation_data.nla_tracks.remove(t)
        for pb in arm.pose.bones:
            pb.location=(0,0,0);pb.rotation_quaternion=(1,0,0,0);pb.rotation_euler=(0,0,0);pb.scale=(1,1,1)
    bpy.context.view_layer.update()
def stats():
    arms=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
    shapes={p.custom_shape for a in arms for p in a.pose.bones if p.custom_shape}
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in shapes]
    lo=Vector((math.inf,)*3);hi=Vector((-math.inf,)*3);triangles=0;vertices=0;weighted=0
    deps=bpy.context.evaluated_depsgraph_get()
    for obj in meshes:
        ev=obj.evaluated_get(deps);mesh=ev.to_mesh();mesh.calc_loop_triangles();triangles+=len(mesh.loop_triangles);vertices+=len(mesh.vertices)
        for v in mesh.vertices:
            p=ev.matrix_world@v.co
            assert all(math.isfinite(n) for n in p),'nonfinite position'
            lo=Vector(map(min,lo,p));hi=Vector(map(max,hi,p))
        assert mesh.uv_layers,'missing UV layer'
        ev.to_mesh_clear()
        if arms:
            for v in obj.data.vertices:
                weights=[g.weight for g in v.groups if g.weight>1e-6]
                assert weights and abs(sum(weights)-1)<1e-4,'invalid FBX skin weights'
                weighted+=1
    return {'meshes':len(meshes),'triangles':triangles,'vertices':vertices,'extent':list(hi-lo),
            'bones':sorted(p.name for a in arms for p in a.data.bones),'weightedVertices':weighted}

def main():
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    ap=argparse.ArgumentParser();ap.add_argument('--only',default='nexus-scout-full-pilot,nexus-scout-mini-pilot,astraeon,prop-crate')
    ids=set(ap.parse_args(args).only.split(','));models=json.loads((ROOT/'unreal/Content/Data/models.json').read_text())['models'];rows=[]
    for item in models:
        if item['id'] not in ids:continue
        prepared=json.loads((STAGING/item['name']/'asset.json').read_text())
        raw=(ROOT/item['source']).read_bytes()
        body=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
        durations={a['name']:max(body['accessors'][s['input']]['max'][0]-body['accessors'][s['input']]['min'][0] for s in a['samplers']) for a in body.get('animations',[])}
        reset();bpy.ops.import_scene.gltf(filepath=str(ROOT/item['source']));rest();source=stats()
        reset();bpy.ops.import_scene.fbx(filepath=str(STAGING/prepared['mesh']));rest();dest=stats()
        assert source['triangles']==dest['triangles'],(item['id'],'triangle drift',source,dest)
        assert source['bones']==dest['bones'],(item['id'],'bone drift',source['bones'],dest['bones'])
        for a,b in zip(source['extent'],dest['extent']):
            assert abs(a-b)<=max(.001,abs(a)*.005),(item['id'],'scale/axis drift',source['extent'],dest['extent'])
        clips=[]
        for name,path in prepared['animations'].items():
            reset();bpy.ops.import_scene.fbx(filepath=str(STAGING/path))
            arms=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
            bones=sorted(b.name for a in arms for b in a.data.bones)
            assert bones==source['bones'],(item['id'],name,'animation skeleton drift')
            actions=list(bpy.data.actions);assert actions,(item['id'],name,'empty animation')
            frame_start=min(a.frame_range[0] for a in actions);frame_end=max(a.frame_range[1] for a in actions)
            assert frame_end>frame_start,(item['id'],name,'zero duration')
            assert any(a.fcurves for a in actions),(item['id'],name,'no transform curves')
            seconds=float((frame_end-frame_start)/bpy.context.scene.render.fps)
            assert abs(seconds-durations[name]) < .001,(item['id'],name,'clip duration drift',seconds,durations[name])
            clips.append({'name':name,'frames':float(frame_end-frame_start),'seconds':seconds,'sourceSeconds':durations[name]})
        rows.append({'id':item['id'],'source':source,'roundtrip':dest,'clips':clips})
        print('[nexo-unreal] ROUNDTRIP '+item['id']+' geometry, UVs, weights, bones and '+str(len(clips))+' clips passed',flush=True)
    assert {r['id'] for r in rows}==ids,'unknown or missing sample ID'
    out=ROOT/'build/unreal';out.mkdir(parents=True,exist_ok=True)
    (out/'fbx-roundtrip.json').write_text(json.dumps({'status':'pass','engine':'Blender '+bpy.app.version_string,'scope':'Source GLB versus re-imported prepared FBX; not Unreal Editor/runtime acceptance','models':rows},indent=2)+'\n')

if __name__=='__main__':main()

"""Render real GLB comparisons with identical camera, lighting and clip time.

blender --background --factory-startup --python-exit-code 1 --python tools/blender/render_asset_comparisons.py -- --before build/lifelike-assets/before --after build/lifelike-assets/sample --ids fauna-fox,neralyth
"""
import argparse
import json
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import render_previews as render

ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..'))


def main():
    argv=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--before',required=True)
    parser.add_argument('--after',default='')
    parser.add_argument('--ids',default='nexus-scout-full-pilot,fauna-fox,neralyth')
    parser.add_argument('--out',default='build/lifelike-assets/renders')
    parser.add_argument('--size',type=int,default=640)
    parser.add_argument('--samples',type=int,default=16)
    args=parser.parse_args(argv)
    records=json.load(open(os.path.join(ROOT,'assets/models/catalog.json')))['assets']+json.load(open(os.path.join(ROOT,'data/character-pilot-models.json')))['assets']
    paths={m['id']:os.path.join(ROOT,m['file']) for m in records}
    output=os.path.abspath(args.out);os.makedirs(output,exist_ok=True)
    rows=[]
    for mid in args.ids.split(','):
        files={'before':os.path.join(os.path.abspath(args.before),mid+'.glb'),
               'after':os.path.join(os.path.abspath(args.after),mid+'.glb') if args.after else paths[mid]}
        bounds=[]
        clip='Fly' if mid=='neralyth' else 'Idle'
        frame=7 if clip=='Fly' else 1
        def load(path):
            render.setup_scene(args.size,args.samples)
            arm,meshes=render.import_model(path)
            if arm:render.set_clip(arm,clip)
            bpy.context.scene.frame_set(frame)
            return meshes
        for path in files.values():bounds.append(render.bounds(load(path)))
        lo=Vector(min(pair[0][i] for pair in bounds) for i in range(3))
        hi=Vector(max(pair[1][i] for pair in bounds) for i in range(3))
        lo.z=min(0,lo.z)
        for state,path in files.items():
            load(path)
            _,center,radius,_=render.place_camera(lo,hi)
            render.add_studio(center,radius)
            image=os.path.join(output,mid+'-'+state+'.png')
            render.render_to(image)
            rows.append({'id':mid,'state':state,'model':path,'image':image,'clip':clip,'frame':frame,'width':args.size,'samples':args.samples})
    with open(os.path.join(output,'renders.json'),'w') as out:
        json.dump({'scope':'Actual imported GLBs rendered in Blender/Cycles CPU; each pair shares camera, lighting, framing bounds and clip time. No concept images or device/FPS acceptance.','images':rows},out,indent=2)


if __name__=='__main__':main()

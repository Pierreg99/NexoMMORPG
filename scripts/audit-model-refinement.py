#!/usr/bin/env python3
"""Compare actual GLBs against a saved baseline, including every animation buffer.

python3 scripts/audit-model-refinement.py --baseline build/lifelike-assets/before --targets build/lifelike-assets/targets.json --report build/lifelike-assets/contracts.json
Khronos and runtime checks remain separate; this audit never infers GPU/device acceptance.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct

ROOT=Path(__file__).resolve().parents[1]
COMPONENT_BYTES={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}
COMPONENTS={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}


def glb(path):
    raw=path.read_bytes()
    assert struct.unpack_from('<III',raw)==(0x46546c67,2,len(raw)),str(path)
    size,kind=struct.unpack_from('<II',raw,12);assert kind==0x4e4f534a
    body=json.loads(raw[20:20+size])
    length,kind=struct.unpack_from('<II',raw,20+size);assert kind==0x004e4942
    return body,raw[28+size:28+size+length],raw


def accessor_bytes(body,binary,index):
    a=body['accessors'][index];assert 'sparse' not in a
    view=body['bufferViews'][a['bufferView']]
    length=COMPONENT_BYTES[a['componentType']]*COMPONENTS[a['type']]
    stride=view.get('byteStride',length)
    offset=view.get('byteOffset',0)+a.get('byteOffset',0)
    return b''.join(binary[offset+i*stride:offset+i*stride+length] for i in range(a['count']))


def animations(body,binary):
    records=[]
    for animation in body.get('animations',[]):
        channels=[]
        for channel in animation['channels']:
            sampler=animation['samplers'][channel['sampler']]
            channels.append((body['nodes'][channel['target']['node']]['name'],channel['target']['path'],
                sampler.get('interpolation','LINEAR'),
                hashlib.sha256(accessor_bytes(body,binary,sampler['input'])).hexdigest(),
                hashlib.sha256(accessor_bytes(body,binary,sampler['output'])).hexdigest()))
        records.append((animation['name'],sorted(channels)))
    return sorted(records)


def triangles(body):
    return sum(body['accessors'][p['indices']]['count']//3 for m in body['meshes'] for p in m['primitives'])


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline',type=Path,required=True)
    parser.add_argument('--targets',type=Path,required=True)
    parser.add_argument('--report',type=Path,required=True)
    args=parser.parse_args()
    rows=[];errors=[]
    for item in json.loads(args.targets.read_text()):
        before=args.baseline/(item['id']+'.glb');after=ROOT/item['file']
        a,abin,araw=glb(before);b,bbin,braw=glb(after)
        problems=[]
        if animations(a,abin)!=animations(b,bbin):problems.append('animation channels or their actual key/time buffers changed')
        names=lambda g:{n.get('name') for n in g['nodes']}
        if not names(a)<=names(b):problems.append('an existing named node was removed')
        joints=lambda g:[[g['nodes'][j]['name'] for j in skin['joints']] for skin in g.get('skins',[])]
        if joints(a)!=joints(b):problems.append('ordered skeleton joints changed')
        if araw==braw:problems.append('model has no actual exported change')
        if item.get('style')=='blocky':
            if len(b['materials'])!=2:problems.append('blocky two-material palette changed')
            for mesh in b['meshes']:
                for primitive in mesh['primitives']:
                    values=accessor_bytes(b,bbin,primitive['attributes']['POSITION'])
                    if any(abs(v/.1-round(v/.1))>1e-4 for (v,) in struct.iter_unpack('<f',values)):
                        problems.append('blocky vertex left the original 0.1m grid')
        row={'id':item['id'],'beforeBytes':len(araw),'afterBytes':len(braw),'beforeTriangles':triangles(a),'afterTriangles':triangles(b),
             'clips':[x[0] for x in animations(b,bbin)],'joints':len(joints(b)[0]),
             'beforeSha256':hashlib.sha256(araw).hexdigest(),'afterSha256':hashlib.sha256(braw).hexdigest(),'problems':problems}
        rows.append(row)
        errors.extend(item['id']+': '+message for message in problems)
    result={'status':'pass' if not errors else 'fail','scope':'Actual GLB byte-level baseline comparison: every animation key/time channel, skeleton order, existing node names, changed exports and legacy blocky grid/palette. Not Khronos, rendered-frame, engine or device acceptance.',
            'models':rows,'animationClips':sum(len(row['clips']) for row in rows),'errors':errors}
    args.report.parent.mkdir(parents=True,exist_ok=True)
    args.report.write_text(json.dumps(result,indent=2)+'\n')
    print(result['status'].upper(),len(rows),'models;',result['animationClips'],'unchanged animation clips')
    for error in errors:print(error)
    raise SystemExit(bool(errors))


if __name__=='__main__':main()

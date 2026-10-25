"""Small, rigged precision fittings fitted to each species' existing skeleton.

Keeps organic surfaces and all existing material slots, bones and animation keys.
The four archived blocky models keep their original grid and two-color palette.
"""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector
import build_models as base_builder
from precision_geometry import panel

ROOT=Path(__file__).resolve().parents[2]


def apply(model, arm=None, scale=None, mapping=None, builder=None):
    bm=builder or base_builder
    profiles=json.loads((ROOT/'data/precision-overdrive.json').read_text())['models']
    profile=next((x for x in profiles if x['id']==model['id']),None)
    if profile is None:return
    arm=arm or next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    family=profile['family']
    mapping=mapping or {}
    if scale is None:
        scale=model.get('scale',1.0)
        if model.get('rig')=='nexo-brute-v1':
            scale=model['heightMeters']/(1.98 if model.get('builder')=='infernal' else 1.8)
    materials={m.name.split('.')[0]:m for m in bpy.data.materials}
    # Use existing palette materials so wildlife retains its identity and budgets.
    def pick(names):
        return next((materials[n] for n in names if n in materials),next(iter(materials.values())))
    main=pick(['steel armor','horn','bone','dark','shell','feather','cream','stone','robe'])
    trim=pick(['gold trim','glow','soulfire','eye','beak','core','belly','moss'])
    if bm.BLOCKY:
        main=materials[bm.BLOCKY['main_from']]
        trim=materials[bm.BLOCKY['accent_from']]
    p=bm.Part('species_overdrive',scale)
    def joint(name):return mapping.get(name,name)
    def at(name,offset=(0,0,0)):
        return tuple(arm.data.bones[joint(name)].head_local/scale+Vector(offset))
    def plate(name,offset,size,mat=main,rot=(0,0,0)):
        pos=at(name,offset)
        if bm.BLOCKY:p.box(pos,size,mat,joint(name))
        else:panel(p,pos,size,mat,joint(name),rot=rot)
    def pin(name,offset,radius):
        p.limb(at(name,offset),at(name,(offset[0],offset[1]+radius*.5,offset[2])),radius,radius,trim,joint(name),seg=6)

    if family in ['nexo-humanoid-v1','scout']:
        for side,sign in [('l',-1),('r',1)]:
            plate('upperarm_'+side,(sign*.025,.055,-.085),(.09,.045,.12))
            plate('calf_'+side,(0,.075,-.055),(.08,.035,.09))
            if not bm.BLOCKY:
                for dx in [-.027,.027]:pin('upperarm_'+side,(dx+sign*.025,.081,-.06),.006)
        plate('pelvis',(0,.13,.025),(.11,.035,.07),trim)
    elif family in ['nexo-dragon-v1','nexo-quadruped-v1']:
        bulk=model.get('bulk',1)
        for side,sign in [('l',-1),('r',1)]:
            # Paired articulated cuffs sit on shoulder/forearm bones, not wing membranes.
            for bone in ['upperarm_'+side,'forearm_'+side]:
                plate(bone,(sign*.025,.055,.045),(.15*bulk,.045,.14*bulk))
                plate(bone,(sign*.025,.083,.045),(.08*bulk,.012,.025),trim)
        for bone in ['neck_01','tail_02']:
            plate(bone,(0,-.025,.08),(.18*bulk,.045,.10),rot=(math.pi/2,0,0))
    elif family=='nexo-phoenix-v1':
        # Light feather-shaped clasps preserve the wing contour and every flight joint.
        for side,sign in [('l',-1),('r',1)]:
            for row in range(3):
                plate('wing_upper_'+side,(sign*(.07+row*.055),.025,-.01),(.05,.024,.10-row*.018),rot=(0,sign*.3,0))
            plate('foot_'+side,(0,0,.045),(.07,.028,.035),trim)
        plate('chest',(0,.19,.025),(.11,.035,.16))
    elif model['id']=='fauna-fox':
        for sign in [-1,1]:
            plate('chest',(sign*.07,.01,.03),(.035,.13,.055))
            pin('chest',(sign*.07,.078,.03),.009)
        plate('spine',(0,-.02,.09),(.09,.05,.026),trim,rot=(math.pi/2,0,0))
    elif model['id']=='fauna-frog':
        # Small dorsal scutes follow the amphibian's low body instead of humanoid armor.
        for row in range(3):
            for sign in [-1,1]:
                plate('spine',(sign*.038,-.045+row*.035,.055),(.024,.018,.027),rot=(math.pi/2,0,0))
    elif family=='nexo-bird-v1':
        for side,sign in [('l',-1),('r',1)]:
            plate('wing_'+side,(sign*.025,-.02,.035),(.045,.025,.065))
            plate('leg_'+side,(0,0,-.025),(.025,.022,.025),trim)
    elif family=='nexo-insect-v1':
        for side,sign in [('l',-1),('r',1)]:
            for row in range(3):
                plate('elytra_'+side,(sign*.015,-.035+row*.035,.045),(.025,.022,.032),rot=(math.pi/2,0,0))
        plate('thorax',(0,.025,.045),(.045,.035,.03),trim)
    elif family=='nexo-brute-v1':
        for side,sign in [('l',-1),('r',1)]:
            plate('lowerarm_'+side,(sign*.035,.075,-.045),(.095,.045,.15))
            pin('lowerarm_'+side,(sign*.035,.103,-.045),.012)
            plate('calf_'+side,(0,.085,-.08),(.10,.04,.11))
        plate('chest',(0,.19,-.015),(.085,.035,.115),trim)
        if model['id']=='enemy-bogwraith':
            for sign in [-1,1]:plate('chest',(sign*.16,.115,.025),(.065,.045,.12))
    else:raise ValueError('Unhandled species profile '+model['id'])
    ob=p.finish(arm)
    ob['precisionOverdrive']='species-v2'
    ob['speciesProfile']=model['id']
    arm['precisionOverdrive']='species-v2'


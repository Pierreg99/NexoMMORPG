"""Portable, baked biological PBR and rigged details. No hair simulation or alpha fur."""
import math
import os

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))


def tile(kind, channel):
    """Versioned deterministic 512px tiles embedded by the glTF exporter."""
    import numpy as np
    name = 'nexo-organic-' + ('v2' if kind=='fur' else 'v1') + '-' + kind + '-' + channel
    cached = bpy.data.images.get(name)
    if cached: return cached
    folder = os.path.join(ROOT, 'build/physical-textures')
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, name + '.png')
    if not os.path.exists(path):
        y, x = np.mgrid[0:512, 0:512].astype(np.float32) / 512
        tau = math.tau
        fine = np.sin(x*tau*37 + .8*np.sin(y*tau*5))*np.sin(y*tau*29)
        if kind == 'fur':
            strand = (0.5 + 0.5*np.sin(x*tau*181 + np.sin(y*tau*11)*2.3+np.sin(x*tau*7+y*tau*3)))**8
            height = strand*.028*(.7+.3*np.cos(y*tau*17)) + fine*.008
            shade = .9 + .035*strand + .025*np.sin(y*tau*4)
            rough = .78 + .12*(1-strand)
        elif kind == 'feather':
            u = (x*8 % 1)-.5
            vane = np.sin((y*64+np.abs(u)*9)*tau)
            shaft = np.exp(-u*u*1500)
            height = shaft*.22 + vane*.035
            shade = .86 + .07*vane + .06*shaft
            rough = .64 + .13*(1-shaft) + .035*vane
        elif kind == 'chitin':
            ribs = np.cos(x*tau*24 + .3*np.sin(y*tau*3))
            height = ribs*.08 + fine*.018
            shade = .86 + .06*ribs + .05*np.sin(y*tau*4)
            rough = .27 + .10*(1+ribs)*.5 + fine*.025
        else:
            pores = (np.sin(x*tau*31)*np.sin(y*tau*27))**6
            height = pores*.065 + fine*.015
            shade = .91 + fine*.045 - pores*.035
            rough = (.38 if kind == 'amphibian' else .65) + fine*.055
        rgba = np.ones((512,512,4), dtype=np.float32)
        if channel == 'normal':
            dx = (np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*3
            dy = (np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*3
            normals = np.stack((-dx,-dy,np.ones_like(dx)),axis=2)
            normals /= np.linalg.norm(normals,axis=2,keepdims=True)
            rgba[:,:,:3] = normals*.5+.5
        else:
            values = shade if channel == 'color' else rough
            # Quantization limits texture noise and archive size on mobile clients.
            values = np.round(np.clip(values,0,1)*127)/127
            rgba[:,:,:3] = values[:,:,None]
        image = bpy.data.images.new(name,width=512,height=512)
        image.colorspace_settings.name = 'sRGB' if channel=='color' else 'Non-Color'
        image.pixels.foreach_set(rgba.ravel())
        image.filepath_raw=path; image.file_format='PNG'; image.save()
        bpy.data.images.remove(image)
    image = bpy.data.images.load(path,check_existing=False)
    image.name=name
    image.colorspace_settings.name = 'sRGB' if channel=='color' else 'Non-Color'
    return image


def surface_material(material, name):
    if name in ('fur','cream'): kind='fur'
    elif name in ('plumage','feather','breast'): kind='feather'
    elif name=='shell': kind='chitin'
    elif name in ('skin','belly','spots'): kind='amphibian'
    elif name=='warm skin': kind='skin'
    else: return False
    nodes,links=material.node_tree.nodes,material.node_tree.links
    bsdf=nodes.get('Principled BSDF')
    color=nodes.new('ShaderNodeTexImage'); color.image=tile(kind,'color')
    tint=nodes.new('ShaderNodeMix'); tint.data_type='RGBA'; tint.blend_type='MULTIPLY'; tint.inputs[0].default_value=1
    tint.inputs[7].default_value=bsdf.inputs['Base Color'].default_value
    links.new(color.outputs['Color'],tint.inputs[6]);links.new(tint.outputs[2],bsdf.inputs['Base Color'])
    normal=nodes.new('ShaderNodeTexImage');normal.image=tile(kind,'normal')
    normal_map=nodes.new('ShaderNodeNormalMap');normal_map.inputs['Strength'].default_value=.55
    links.new(normal.outputs['Color'],normal_map.inputs['Color']);links.new(normal_map.outputs['Normal'],bsdf.inputs['Normal'])
    rough=nodes.new('ShaderNodeTexImage');rough.image=tile(kind,'roughness')
    links.new(rough.outputs['Color'],bsdf.inputs['Roughness'])
    if kind=='chitin':bsdf.inputs['Metallic'].default_value=.08
    material['nexoOrganicSurface']=kind
    return True


def blocky_surface(material, family):
    """Keep both original colors/grid silhouettes; add only subtle normal relief."""
    from physical_assets import detail_tile
    nodes,links=material.node_tree.nodes,material.node_tree.links
    bsdf=nodes.get('Principled BSDF')
    normal=nodes.new('ShaderNodeTexImage');normal.image=detail_tile('keratin' if family=='nexo-humanoid-v1' else 'scales','nor')
    normal_map=nodes.new('ShaderNodeNormalMap');normal_map.inputs['Strength'].default_value=.2
    links.new(normal.outputs['Color'],normal_map.inputs['Color']);links.new(normal_map.outputs['Normal'],bsdf.inputs['Normal'])


def feather(part, base, tip, width, material, bone):
    """Closed, raised feather vane with a real ridge, rather than a flat card."""
    base,tip=Vector(base),Vector(tip); direction=tip-base
    across=direction.cross(Vector((0,0,1))).normalized()*width
    outline=[base,base+direction*.35+across,base+direction*.75+across*.65,tip,
             base+direction*.75-across*.65,base+direction*.35-across]
    ridge=base+direction*.48+Vector((0,0,width*.18))
    underside=base+direction*.48-Vector((0,0,width*.06))
    for i in range(6):
        j=(i+1)%6
        part.poly([tuple(outline[i]),tuple(outline[j]),tuple(ridge)],[{bone:1}]*3,material,smooth=True)
        part.poly([tuple(outline[j]),tuple(outline[i]),tuple(underside)],[{bone:1}]*3,material,smooth=True)


def fauna_details(model, Part):
    mid=model['id']
    if not mid.startswith('fauna-'): return
    arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    mats={m.name.split('.')[0]:m for m in bpy.data.materials}
    p=Part('organic_detail')
    if mid=='fauna-fox':
        fur,cream,dark=mats['fur'],mats['cream'],mats['dark']
        for sx,side in [(-1,'l'),(1,'r')]:
            p.sphere((sx*.035,.371,.366),(.004,.003,.008),dark,'head',seg=8,rings=5)
            for j in range(4):
                p.limb((sx*.065,.273-j*.012,.34-j*.013),(sx*(.095+j*.006),.24-j*.014,.325-j*.014),.018,0,fur,'head',seg=6)
            for j in range(3):
                p.limb((sx*.026,.405,.333-j*.003),(sx*.085,.39-j*.014,.337-j*.005),.0008,0,cream,'head',seg=6)
            for bone,y in [('forearm_'+side,.205),('shin_'+side,-.167)]:
                for toe in range(3):
                    p.limb((sx*.102+(toe-1)*.01,y+.012,.014),(sx*.102+(toe-1)*.01,y+.035,.005),.003,0,cream,bone,seg=6)
        for j in range(8):
            angle=j*math.tau/8
            tuft_material=cream if math.sin(angle)<-.2 else fur
            p.limb((.09*math.cos(angle),.14,.30+.085*math.sin(angle)),(.12*math.cos(angle),.065,.30+.11*math.sin(angle)),.025,0,tuft_material,'chest',seg=6)
        for sx in [-1,1]:
            for j in range(5):
                y=-.26-j*.042
                p.limb((sx*.025,y,.32),(sx*.085,y-.045,.32-j*.004),.022,0,fur,'tail_01' if j<2 else 'tail_02',seg=6)
    elif mid=='fauna-frog':
        skin,belly,spots=mats['skin'],mats['belly'],mats['spots']
        for row in range(4):
            for col in [-1,0,1]:
                p.sphere((col*.018,-.045+row*.021,.099-abs(col)*.003),(.004,.005,.002),skin,'spine',seg=6,rings=4)
        for sx,side in [(-1,'l'),(1,'r')]:
            p.sphere((sx*.012,.092,.086),(.0015,.002,.001),spots,'head',seg=6,rings=4)
            for joint,x,y,toes in [('forearm_'+side,.049,.060,4),('shin_'+side,.063,-.049,5)]:
                for toe in range(toes):
                    spread=(toe-(toes-1)*.5)*.007
                    start=(sx*x,y,.006)
                    end=(sx*x+spread,y+.02,.004)
                    p.limb(start,end,.0018,.001,belly,joint,seg=6)
                    p.sphere(end,(.0025,.003,.001),belly,joint,seg=6,rings=4)
        p.sphere((0,.073,.059),(.025,.018,.013),belly,'head',seg=12,rings=7)
    elif mid=='fauna-bird':
        plum,breast=mats['plumage'],mats['breast']
        for sx,side in [(-1,'l'),(1,'r')]:
            for j in range(8):
                x=.06+j*.018
                feather(p,(sx*x,.008,.122),(sx*(x+.012),-.045-j*.005,.113),.010,plum,'wing_'+side if x<.11 else 'wingtip_'+side)
            for j in range(3):
                feather(p,(sx*.027,.04-j*.018,.12),(sx*.033,.014-j*.018,.103),.011,breast,'body')
        for j in range(5):
            feather(p,((j-2)*.004,-.045,.092),((j-2)*.018,-.137,.078),.012,plum,'tail')
    elif mid=='fauna-beetle':
        shell,body=mats['shell'],mats['body']
        for sx,side in [(-1,'l'),(1,'r')]:
            for rib in range(5):
                x=sx*(.008+rib*.0045)
                def point(y):
                    radial=max(.05,1-((abs(x)-.018)/.02)**2-((y+.045)/.058)**2)
                    return (x,y,.062+.014*math.sqrt(radial)+.0007)
                for row in range(5):
                    p.limb(point(-.09+row*.017),point(-.09+(row+1)*.017),.00065,.00065,shell,'elytra_'+side,seg=6)
            p.sphere((sx*.03,.1,.075),(.002,.003,.002),body,'head',seg=8,rings=5)
            for pos,y in [('f',.05),('m',0),('h',-.05)]:
                for j in range(2):
                    p.limb((sx*(.06+j*.005),y,.018-j*.008),(sx*(.065+j*.005),y-.004,.016-j*.008),.001,0,body,'leg_'+pos+'_'+side,seg=6)
    p.finish(arm)


def phoenix_details(Part, arm, scale, mats):
    plum,feather_mat=mats
    p=Part('layered_plumage',scale)
    for sx,side in [(-1,'l'),(1,'r')]:
        for j in range(12):
            x=.45+j*.12
            joint='wing_upper_'+side if x<.75 else 'wing_fore_'+side if x<1.35 else 'wing_tip_'+side
            feather(p,(sx*x,.12,1.51),(sx*(x+.08),-.38-j*.017,1.45),.075,feather_mat,joint)
        for row in range(3):
            feather(p,(sx*.14,.27-row*.08,1.43-row*.05),(sx*.20,.18-row*.08,1.29-row*.05),.07,plum,'chest')
    for j in range(7):
        a=(j-3)*.13
        feather(p,(math.sin(a)*.1,-.55,.79),(math.sin(a),-1.55,.55),.07,feather_mat,'tail_02')
    p.finish(arm)

"""Portable glTF PBR materials and modeled details; CC0 sources stay in the repo."""
import math
import os
import bpy

def detail_tile(kind, channel):
    """Small baked, portable normal/roughness tiles; no runtime-only noise nodes."""
    import numpy as np
    name = 'nexo-refined-' + kind + '-' + channel
    existing = bpy.data.images.get(name)
    if existing:
        return existing
    folder = os.path.join(ROOT, 'build/physical-textures')
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, name + '.png')
    if not os.path.exists(path):
        y, x = np.mgrid[0:512, 0:512].astype(np.float32) / 512
        if kind == 'scales':
            row = np.floor(y * 12)
            u = ((x * 16 + (row % 2) * .5) % 1 - .5) / .55
            v = ((y * 12) % 1 - .5) / .56
            dome = np.maximum(0, 1 - u*u - v*v) ** .7
            height = dome * .75 + .035 * np.sin(x*math.tau*96) * np.sin(y*math.tau*72)
        else:
            height = .15*np.sin(x*math.tau*38 + .8*np.sin(y*math.tau*6)) + .08*np.sin(x*math.tau*83)
        rgba = np.ones((512,512,4), dtype=np.float32)
        if channel == 'nor':
            dx = (np.roll(height,-1,axis=1)-np.roll(height,1,axis=1)) * 4
            dy = (np.roll(height,-1,axis=0)-np.roll(height,1,axis=0)) * 4
            normals = np.stack((-dx,-dy,np.ones_like(dx)),axis=2)
            normals /= np.linalg.norm(normals,axis=2,keepdims=True)
            rgba[:,:,:3] = normals*.5+.5
        else:
            value = .48 + .27 * (1-height) if kind == 'scales' else .38+.18*(height+.3)
            rgba[:,:,:3] = np.clip(value, .2, .9)[:,:,None]
        image = bpy.data.images.new(name, width=512, height=512)
        image.colorspace_settings.name = 'Non-Color'
        image.pixels.foreach_set(rgba.ravel())
        image.filepath_raw = path; image.file_format = 'PNG'; image.save()
        bpy.data.images.remove(image)
    image = bpy.data.images.load(path, check_existing=False)
    image.name = name; image.colorspace_settings.name = 'Non-Color'
    return image

def bark_image(channel):
    name = 'nexo-bark-' + channel
    existing = bpy.data.images.get(name)
    if existing: return existing
    source = os.path.join(ROOT, 'assets/textures/auralis/bark-' + {'diff':'color','nor_gl':'normal','rough':'roughness'}[channel] + '.jpg')
    cache = os.path.join(ROOT, 'build/physical-textures', name+'.jpg')
    os.makedirs(os.path.dirname(cache), exist_ok=True)
    if not os.path.exists(cache):
        image = bpy.data.images.load(source, check_existing=False)
        image.colorspace_settings.name = 'sRGB' if channel == 'diff' else 'Non-Color'
        image.scale(512,512); image.filepath_raw=cache; image.file_format='JPEG'; image.save()
        bpy.data.images.remove(image)
    image = bpy.data.images.load(cache, check_existing=False)
    image.name=name; image.colorspace_settings.name='sRGB' if channel=='diff' else 'Non-Color'
    return image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))

def image(asset, channel):
    name = asset + '-' + channel
    existing = bpy.data.images.get(name)
    if existing:
        return existing
    source = os.path.join(ROOT, 'assets/textures/physical', name + '.jpg')
    if not os.path.exists(source):
        raise RuntimeError('Missing photographic source: ' + source)
    cache = os.path.join(ROOT, 'build/physical-textures')
    os.makedirs(cache, exist_ok=True)
    path = os.path.join(cache, name + '.jpg')
    if not os.path.exists(path):
        im = bpy.data.images.load(source, check_existing=False)
        im.colorspace_settings.name = 'sRGB' if channel == 'diff' else 'Non-Color'
        im.scale(512, 512)
        im.filepath_raw = path
        im.file_format = 'JPEG'
        im.save()
        bpy.data.images.remove(im)
    im = bpy.data.images.load(path, check_existing=False)
    im.name = name
    im.colorspace_settings.name = 'sRGB' if channel == 'diff' else 'Non-Color'
    return im

def material(m, name):
    """Use glTF-exportable texture nodes, rather than Blender-only noise shaders."""
    name = name.lower()
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    m['nexoAuthoredPBR'] = True
    from overdrive_surfaces import apply
    if apply(m,name):return
    from lifelike_details import surface_material
    if surface_material(m,name): return
    if any(k in name for k in ('glass', 'liquid', 'crystal')):
        bsdf.inputs['Transmission Weight'].default_value = .88 if 'glass' in name else .22
        bsdf.inputs['IOR'].default_value = 1.46
        bsdf.inputs['Roughness'].default_value = .12
        return
    if bsdf.inputs['Emission Strength'].default_value > 0 and any(k in name for k in ('glow','core','rune','visor','emblem','neon')):
        return
    if 'horn' in name or name == 'bone':
        bsdf.inputs['Metallic'].default_value = .05
        nodes, links = m.node_tree.nodes, m.node_tree.links
        texture=nodes.new('ShaderNodeTexImage');texture.image=detail_tile('keratin','nor')
        normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.4
        links.new(texture.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],bsdf.inputs['Normal'])
        rough=nodes.new('ShaderNodeTexImage');rough.image=detail_tile('keratin','rough')
        links.new(rough.outputs['Color'],bsdf.inputs['Roughness'])
        return
    if any(k in name for k in ('steel','metal','trim','gold','armor','rim','brass')):
        asset = 'metal_plate'
        bsdf.inputs['Metallic'].default_value = max(.75, bsdf.inputs['Metallic'].default_value)
    elif any(k in name for k in ('fabric','cloth','shirt','cape','secondary','mantle','robe')):
        asset = 'denim_fabric'
    elif any(k in name for k in ('stone','moss')):
        asset = 'brown_mud_02' if 'moss' in name else 'dark_rock_02'
    elif any(k in name for k in ('wood','logs','rod','cork')) or name == 'face':
        asset = 'bark'
    elif any(k in name for k in ('leather','hide','membrane','boot','strap','saddle','base')):
        asset = 'brown_leather'
    else:
        return
    nodes, links = m.node_tree.nodes, m.node_tree.links
    source_image = bark_image if asset == 'bark' else lambda channel: image(asset,channel)
    color = nodes.new('ShaderNodeTexImage'); color.image = source_image('diff')
    # Blender 4.3's glTF exporter recognizes the modern Mix node's constant factor.
    tint = nodes.new('ShaderNodeMix'); tint.data_type = 'RGBA'; tint.blend_type = 'MULTIPLY'; tint.inputs[0].default_value = 1
    tint.inputs[7].default_value = bsdf.inputs['Base Color'].default_value
    links.new(color.outputs['Color'], tint.inputs[6]); links.new(tint.outputs[2], bsdf.inputs['Base Color'])
    scaled_hide = name == 'hide'
    rough = nodes.new('ShaderNodeTexImage'); rough.image = detail_tile('scales','rough') if scaled_hide else source_image('rough')
    links.new(rough.outputs['Color'], bsdf.inputs['Roughness'])
    normal = nodes.new('ShaderNodeTexImage'); normal.image = detail_tile('scales','nor') if scaled_hide else source_image('nor_gl')
    normal_map = nodes.new('ShaderNodeNormalMap'); normal_map.inputs['Strength'].default_value = .8 if scaled_hide else .5
    links.new(normal.outputs['Color'], normal_map.inputs['Color']); links.new(normal_map.outputs['Normal'], bsdf.inputs['Normal'])

def item_details(model, Part, materials):
    """Separate modeled seams, rivets, chain links and fittings retain existing sockets."""
    mid = model['id']
    if not mid.startswith('item-'):
        return
    mats = list(materials)
    if not mats:
        return
    metal = next((m for m in mats if any(t in m.name for t in ('trim','gold','steel','rim'))), mats[0])
    base = mats[0]
    p = Part('crafted_detail')
    bone = 'spin' if model.get('rig') == 'nexo-relic-v1' else 'root'
    def stud(loc, r=.006):
        p.sphere(loc, (r,r,r*.65), metal, bone, seg=8, rings=5)
    if mid == 'item-helmet':
        for sign in (-1,1):
            for j in range(6):
                stud((sign*.126, .085-j*.025, .105), .006)
            for j in range(4):
                p.limb((sign*.05,.146,.13+j*.015),(sign*.105,.14,.13+j*.015),.002,.002,metal,bone,seg=6)
    elif mid == 'item-chestplate':
        for j in range(4):
            p.limb((-.16, .12, .14+j*.035),(.16,.12,.14+j*.035),.007,.007,metal,bone,seg=10)
            for sign in (-1,1): stud((sign*.15,.135,.14+j*.035))
        for sign in (-1,1):
            for j in range(5): stud((sign*.22, .045, .36+j*.018))
    elif mid in ('item-boots','item-gauntlets'):
        for j in range(5):
            if mid == 'item-boots':
                p.limb((-.035,.068,.11+j*.026),(.035,.068,.11+j*.026),.004,.004,metal,bone,seg=8)
            else:
                stud((.015+j*.026,.043,.26-j*.035),.004)
    elif mid == 'item-shield':
        for j in range(24):
            a=j*math.tau/24
            stud((-.04,.29*math.cos(a),.36+.29*math.sin(a)),.008)
        for j in range(5):
            y=(j-2)*.095; span=math.sqrt(max(.01,.28**2-y*y))
            p.limb((-.032,y,.36-span),(-.032,y,.36+span),.002,.002,metal,bone,seg=6)
    elif mid == 'item-potion':
        p.torus((0,0,.143),.026,.003,metal,bone,maj=32,mino=6)
        for j in range(8): stud((.026*math.cos(j*math.tau/8),.026*math.sin(j*math.tau/8),.155),.002)
    elif mid == 'item-scroll':
        for j in range(7):
            length=.06+.025*math.sin(j*3.7)
            p.limb((-length,.045+j*.012,.005),(length,.045+j*.012,.005),.0009,.0009,mats[1],bone,seg=6)
    elif mid == 'item-amulet':
        # Individual alternating links, rather than the former single chain cylinder.
        for j in range(12):
            p.torus((.008*math.sin(j*.5),0,.285+j*.011),.007,.0016,metal,bone,maj=12,mino=5)
    elif mid in ('item-artifact','item-crystal'):
        for j in range(24):
            a=j*math.tau/24
            stud((.13*math.cos(a),.13*math.sin(a),.2),.003)
    else:
        return
    if p.bm.verts:
        arm = next((o for o in bpy.context.scene.objects if o.type=='ARMATURE'),None)
        # Keep the rig's required node names; detail is an additional mesh.
        p.finish(arm)

def dragon_details(Part, arm, scale, bulk, mats):
    """Overlapping dorsal scutes, brow ridges and articulated knuckles."""
    hide, horn, glow = mats
    p = Part('anatomical_detail', scale)
    for row in range(7):
        y=.75-row*.16
        bone='chest' if row<2 else 'spine' if row<5 else 'pelvis'
        for sign in (-1,1):
            p.sphere((sign*.24*bulk,y,1.25*bulk),(.085,.12,.035),horn,bone,seg=8,rings=5,rot=(0,sign*.45,.15))
    for sign in (-1,1):
        p.limb((sign*.075,1.42,1.92),(sign*.15,1.52,1.92),.022,.008,hide,'head',seg=12)
        for j in range(5):
            p.limb((sign*.06,1.5+j*.034,1.747),(sign*.06,1.5+j*.034,1.704),.007,0,horn,'jaw',seg=8)
    # Overlapping ventral scutes catch real highlights along the belly and neck.
    for row in range(8):
        y=.75-row*.13
        joint='chest' if row<3 else 'spine' if row<6 else 'pelvis'
        p.sphere((0,y,.805*bulk),(.19*bulk,.085,.025),horn,joint,seg=10,rings=5)
    for sign in (-1,1):
        # A bony eye socket/rim gives the emissive iris a recessed anatomical edge.
        p.sphere((sign*.111,1.48,1.88),(.047,.018,.035),hide,'head',seg=12,rings=7)
        p.limb((sign*.128,1.48,1.9),(sign*.18,1.31,1.95),.012,.005,horn,'head',seg=10)
        # Nostril rims, cheek tendons and individually shaped jaw teeth use existing materials.
        p.sphere((sign*.066,1.65,1.814),(.023,.029,.014),hide,'head',seg=14,rings=8)
        p.limb((sign*.126,1.47,1.76),(sign*.065,1.64,1.724),.013,.006,hide,'jaw',seg=10)
        for j in range(6):
            y=1.44+j*.032
            p.limb((sign*.063,y,1.755),(sign*.061,y+.007,1.718),.006,0,horn,'head',seg=6)
        for side,joint,x,y in [('front','hand_',.36,.73),('rear','foot_',.38,-.17)]:
            bone=joint+('l' if sign<0 else 'r')
            for toe in range(3):
                p.sphere((sign*x+(toe-1)*.045,y,.08),(.025,.045,.022),hide,bone,seg=10,rings=6)
    p.finish(arm)
    from precision_geometry import panel
    modules=Part('overdrive_modules',scale)
    for joint,y,z in [('chest',.62,1.49),('spine',.30,1.43),('pelvis',-.14,1.34)]:
        for sign in [-1,1]:
            at=(sign*.16*bulk,y,z*bulk)
            panel(modules,at,(.12*bulk,.025,.18),horn,joint,rot=(math.pi/2,0,0))
            panel(modules,(at[0],at[1],at[2]+.014),(.065*bulk,.004,.011),glow,joint,rot=(math.pi/2,0,0))
    modules.finish(arm)

def guardian_details(model, Part):
    """Actual rigged plates/ribs/claws, rather than a lighting-only guardian change."""
    if model['id'] not in ('enemy-shardling','enemy-bogwraith'): return
    arm = next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    scale=model.get('heightMeters',1.8)/1.8
    materials={m.name.split('.')[0]:m for m in bpy.data.materials}
    p=Part('crafted_guardian',scale)
    if model['id']=='enemy-shardling':
        stone,core,crystal=materials['stone'],materials['core'],materials['crystal']
        def plate(at,rx,rz,depth,bone,mat=stone):
            x,y,z=at
            ring=[(x+rx*math.cos(i*math.tau/8),y,z+rz*math.sin(i*math.tau/8)) for i in range(8)]
            front=(x,y+depth,z+.025)
            rear=(x,y-.018,z)
            for i in range(8):
                j=(i+1)%8
                p.poly([ring[i],ring[j],front],[{bone:1}]*3,mat,smooth=False)
                p.poly([ring[j],ring[i],rear],[{bone:1}]*3,mat,smooth=False)
        for sx in (-1,1):
            # Split breast plates leave the original luminous heart visible.
            plate((sx*.135,.16,1.32),.13,.18,.06,'chest')
        for j in range(3): plate((0,.16,1.13-j*.055),.18-j*.018,.045,.045,'spine')
        for sx,side in [(-1,'l'),(1,'r')]:
            plate((sx*.3,.08,1.43),.145,.105,.065,'shoulder_'+side)
            plate((sx*.11,.075,.53),.105,.11,.065,'calf_'+side)
            plate((sx*.46,.065,1.08),.105,.1,.045,'lowerarm_'+side)
            for j in range(4):
                a=(sx*(.52+j*.025),.06,.89)
                b=(sx*(.53+j*.026),.105,.78)
                p.limb(a,b,.017,.009,core,'hand_'+side,seg=8)
            for j in range(3):
                p.limb((sx*.14,.16,1.27-j*.04),(sx*.19,.13,1.28-j*.04),.006,.006,crystal,'chest',seg=6)
            plate((sx*.063,.118,1.685),.071,.028,.025,'head')
            for j in range(3):
                p.limb((sx*(.25+j*.036),-.005,1.48),(sx*(.28+j*.04),-.01,1.56-j*.02),.013,0,crystal,'shoulder_'+side,seg=6)
    else:
        robe,bone=materials['robe'],materials['bone']
        # Sculpted ribcage and folded, frayed robe panels preserve the existing rig.
        for row in range(5):
            for sx in [-1,1]:
                p.limb((sx*.025,.165,1.38-row*.055),(sx*(.15-row*.012),.19,1.35-row*.055),.012,.007,bone,'chest',seg=10)
        for j in range(12):
            a=math.tau*j/12
            x,y=math.cos(a),math.sin(a)
            top=(x*.205,y*.205,1.4)
            lo=(x*.29,y*.29,.88)
            p.poly([top,(top[0]+.016,top[1]+.014,top[2]),(lo[0]+.018,lo[1]+.015,lo[2]),lo],[{'chest':1}]*4,robe,smooth=True)
        for sx,side in [(-1,'l'),(1,'r')]:
            for j in range(3):
                p.sphere((sx*(.225+j*.026),.012,1.44-j*.024),(.026,.035,.015),bone,'shoulder_'+side,seg=8,rings=5)
            p.limb((sx*.015,.095,1.73),(sx*.065,.11,1.71),.008,.012,bone,'head',seg=10)
            for j in range(4):
                p.limb((sx*(.51+j*.022),.018,.94),(sx*(.54+j*.024),.034,.85),.006,.003,bone,'hand_'+side,seg=6)
    p.finish(arm)

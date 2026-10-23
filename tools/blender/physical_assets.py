"""Portable glTF PBR materials and modeled details; CC0 sources stay in the repo."""
import math
import os
import bpy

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
    if any(k in name for k in ('glass', 'liquid', 'crystal')):
        bsdf.inputs['Transmission Weight'].default_value = .88 if 'glass' in name else .22
        bsdf.inputs['IOR'].default_value = 1.46
        bsdf.inputs['Roughness'].default_value = .12
        return
    if bsdf.inputs['Emission Strength'].default_value > 0 and any(k in name for k in ('glow','core','rune','visor','emblem','neon')):
        return
    if 'horn' in name:
        bsdf.inputs['Metallic'].default_value = .05
        return
    if any(k in name for k in ('steel','metal','trim','gold','armor','rim','brass')):
        asset = 'metal_plate'
        bsdf.inputs['Metallic'].default_value = max(.75, bsdf.inputs['Metallic'].default_value)
    elif any(k in name for k in ('fabric','cloth','shirt','cape','secondary','mantle')):
        asset = 'denim_fabric'
    elif any(k in name for k in ('leather','hide','membrane','boot','strap','saddle','base')):
        asset = 'brown_leather'
    else:
        return
    nodes, links = m.node_tree.nodes, m.node_tree.links
    color = nodes.new('ShaderNodeTexImage'); color.image = image(asset, 'diff')
    # Blender 4.3's glTF exporter recognizes the modern Mix node's constant factor.
    tint = nodes.new('ShaderNodeMix'); tint.data_type = 'RGBA'; tint.blend_type = 'MULTIPLY'; tint.inputs[0].default_value = 1
    tint.inputs[7].default_value = bsdf.inputs['Base Color'].default_value
    links.new(color.outputs['Color'], tint.inputs[6]); links.new(tint.outputs[2], bsdf.inputs['Base Color'])
    rough = nodes.new('ShaderNodeTexImage'); rough.image = image(asset, 'rough')
    links.new(rough.outputs['Color'], bsdf.inputs['Roughness'])
    normal = nodes.new('ShaderNodeTexImage'); normal.image = image(asset, 'nor_gl')
    normal_map = nodes.new('ShaderNodeNormalMap'); normal_map.inputs['Strength'].default_value = .35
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
    hide, horn = mats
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
    p.finish(arm)

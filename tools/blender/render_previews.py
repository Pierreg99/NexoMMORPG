"""Render preview images of the exported GLBs (imports the real .glb files, so previews show what ships).

blender --background --factory-startup --python tools/blender/render_previews.py -- \
    --repo . [--out assets/models/previews] [--only pyrax] [--size 1024] [--samples 48] \
    [--anim pyrax:Fly:frames_dir] [--turntable astraeon:Idle:frames_dir]

Default: one still per model in a representative pose (avatar Walk, dragons Fly, phoenix Fly) at mid-clip;
static props in rest pose, animated props in their first clip (chest: Open, nearly fully open).
--anim renders every frame of one clip; --turntable renders a 360 deg orbit (frames_dir gets 0001.png ...).
Engine: Cycles CPU (works headless without a GPU), OpenImageDenoise.
"""
import argparse
import json
import math
import os
import sys

import bpy
from mathutils import Vector

POSES = {'nexo-humanoid-v1': ('Walk', 0.3), 'nexo-quadruped-v1': ('Jump', 0.5), 'nexo-dragon-v1': ('Fly', 0.25), 'nexo-phoenix-v1': ('Fly', 0.3)}
OVERRIDE = {'pyrax': ('Attack_A', 0.45), 'terragon': ('Attack_A', 0.45)}
# Rigless props render in rest pose; nexo-prop-v1 props use their first clip at mid-clip unless overridden.
PROP_POSES = {'prop-chest': ('Open', 0.9)}


def pose_for(model):
    mid, rig = model['id'], model.get('rig')
    if mid in OVERRIDE:
        return OVERRIDE[mid]
    if model.get('variantOf') in OVERRIDE:  # variants (e.g. blocky) use the original's pose for comparison
        return OVERRIDE[model['variantOf']]
    if mid in PROP_POSES:
        return PROP_POSES[mid]
    if not rig:
        return (None, 0.0)
    if rig in POSES:
        return POSES[rig]
    return (model['clips'][0], 0.5)


def setup_scene(size, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = bool(getattr(bpy.app.build_options, 'openimagedenoise', False))
    sc.cycles.max_bounces = 4
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.render.image_settings.compression = 100
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.render.fps = 30
    world = bpy.data.worlds.new('studio')
    world.use_nodes = True
    bg = world.node_tree.nodes['Background']
    bg.inputs['Color'].default_value = (0.05, 0.062, 0.08, 1)
    bg.inputs['Strength'].default_value = 1.0
    sc.world = world
    return sc


def add_studio(center, radius):
    # floor with a soft cyclorama-like falloff
    bpy.ops.mesh.primitive_plane_add(size=radius * 600, location=(center.x, center.y, 0))
    floor = bpy.context.object
    m = bpy.data.materials.new('floor')
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (0.11, 0.13, 0.16, 1)
    b.inputs['Roughness'].default_value = 0.55
    floor.data.materials.append(m)

    def area(name, loc, energy, size, color=(1, 1, 1)):
        d = bpy.data.lights.new(name, 'AREA')
        d.energy, d.size, d.color = energy, size, color
        o = bpy.data.objects.new(name, d)
        bpy.context.scene.collection.objects.link(o)
        o.location = center + Vector(loc) * radius
        o.rotation_euler = (center - o.location).to_track_quat('-Z', 'Y').to_euler()
    k = radius * radius
    area('key', (2.2, 2.4, 3.2), 450 * k, 2.5 * radius)
    area('fill', (-3.0, 1.5, 1.5), 120 * k, 3.0 * radius, (0.75, 0.85, 1.0))
    area('rim', (-0.5, -3.0, 2.5), 300 * k, 2.0 * radius, (0.6, 0.95, 1.0))


def import_model(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before]
    arm = next((o for o in objs if o.type == 'ARMATURE'), None)   # None for rigless props
    # the glTF importer adds a unit 'Icosphere' bone-shape mesh; it must not count for framing
    shapes = {pb.custom_shape for pb in arm.pose.bones if pb.custom_shape} if arm else set()
    return arm, [o for o in objs if o.type == 'MESH' and o not in shapes]


def set_clip(arm, clip):
    act = next((a for a in bpy.data.actions if a.name == clip or a.name.startswith(clip + '_')), None)
    if act is None:
        raise SystemExit(f'clip {clip} not found: {[a.name for a in bpy.data.actions]}')
    ad = arm.animation_data or arm.animation_data_create()
    for t in list(ad.nla_tracks):
        ad.nla_tracks.remove(t)
    ad.action = act
    if hasattr(ad, 'action_slot') and getattr(act, 'slots', None) and len(act.slots):
        ad.action_slot = act.slots[0]
    start, end = (int(round(v)) for v in act.frame_range)
    return start, end


def bounds(meshes):
    dg = bpy.context.evaluated_depsgraph_get()
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in meshes:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        for v in me.vertices:
            p = ev.matrix_world @ v.co
            lo = Vector(map(min, lo, p))
            hi = Vector(map(max, hi, p))
        ev.to_mesh_clear()
    return lo, hi


def place_camera(lo, hi, direction=(0.75, 1.0, 0.45), lens=55):
    center = (lo + hi) / 2
    radius = (hi - lo).length / 2
    cam_d = bpy.data.cameras.new('cam')
    cam_d.lens = lens
    cam = bpy.data.objects.new('cam', cam_d)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    fov = 2 * math.atan(cam_d.sensor_width / (2 * lens))
    dist = radius / math.sin(fov / 2) * 1.05
    d = Vector(direction).normalized()
    cam.location = center + d * dist
    cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam_d.clip_end = max(1000.0, radius * 1000)
    return cam, center, radius, dist


def render_to(path):
    sc = bpy.context.scene
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument('--repo', default='.')
    ap.add_argument('--out', default='assets/models/previews')
    ap.add_argument('--only', default='')
    ap.add_argument('--size', type=int, default=1024)
    ap.add_argument('--samples', type=int, default=48)
    ap.add_argument('--include-pilots', action='store_true')
    ap.add_argument('--anim', default='', help='id:Clip:outdir — render all frames of one clip')
    ap.add_argument('--turntable', default='', help='id:Clip:outdir[:frames] — 360 deg orbit at mid-clip pose')
    a = ap.parse_args(argv)
    repo = os.path.abspath(a.repo)
    cfg = json.load(open(os.path.join(repo, 'tools/blender/models.json')))
    if a.include_pilots:
        for pilot in json.load(open(os.path.join(repo,'data/character-pilot-models.json')))['assets']:
            cfg['models'].append({**pilot,'rig':'nexo-scout-pilot-rig-16','clips':['Idle','Walk','Run']})
    files = {m['id']: os.path.join(repo,m.get('file','assets/models/'+m['id']+'.glb')) for m in cfg['models']}

    def load(mid):
        setup_scene(a.size, a.samples)
        return import_model(files[mid])

    if a.anim:
        mid, clip, outdir = a.anim.split(':')
        arm, meshes = load(mid)
        start, end = set_clip(arm, clip)
        sc = bpy.context.scene
        lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
        for f in range(start, end + 1, 2):  # frame the whole clip
            sc.frame_set(f)
            l, h = bounds(meshes)
            lo, hi = Vector(map(min, lo, l)), Vector(map(max, hi, h))
        lo.z = 0.0
        direction = (-.85, 1.0, .55) if mid == 'item-shield' else (.75, 1.0, .45)
        cam, center, radius, _ = place_camera(lo, hi, direction=direction)
        add_studio(center, radius)
        os.makedirs(outdir, exist_ok=True)
        for i, f in enumerate(range(start, end)):  # last frame == first for loops
            sc.frame_set(f)
            render_to(os.path.join(outdir, f'{i + 1:04d}.png'))
        return

    if a.turntable:
        parts = a.turntable.split(':')
        mid, clip, outdir = parts[:3]
        n = int(parts[3]) if len(parts) > 3 else 48
        arm, meshes = load(mid)
        start, end = set_clip(arm, clip)
        sc = bpy.context.scene
        sc.frame_set((start + end) // 2)
        lo, hi = bounds(meshes)
        lo.z = 0.0
        center = (lo + hi) / 2
        r = max((hi - lo).x, (hi - lo).y) / 2
        lo2, hi2 = center - Vector((r, r, (hi - lo).z / 2)), center + Vector((r, r, (hi - lo).z / 2))
        cam, center, radius, dist = place_camera(lo2, hi2)
        add_studio(center, radius)
        os.makedirs(outdir, exist_ok=True)
        base = cam.location - center
        for i in range(n):
            ang = 2 * math.pi * i / n
            rot = Vector((base.x * math.cos(ang) - base.y * math.sin(ang), base.x * math.sin(ang) + base.y * math.cos(ang), base.z))
            cam.location = center + rot
            cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
            render_to(os.path.join(outdir, f'{i + 1:04d}.png'))
        return

    out = os.path.join(repo, a.out)
    os.makedirs(out, exist_ok=True)
    only = set(filter(None, a.only.split(',')))
    for m in cfg['models']:
        mid = m['id']
        if only and mid not in only:
            continue
        clip, t = pose_for(m)
        arm, meshes = load(mid)
        if clip:
            start, end = set_clip(arm, clip)
            bpy.context.scene.frame_set(int(round(start + (end - start) * t)))
        lo, hi = bounds(meshes)
        lo.z = 0.0
        direction = (-.85, 1.0, .55) if mid == 'item-shield' else (.75, 1.0, .45)
        cam, center, radius, _ = place_camera(lo, hi, direction=direction)
        add_studio(center, radius)
        path = os.path.join(out, f'{mid}.png')
        render_to(path)
        print(f'[nexo] preview {path} ({clip or "rest pose"} @ {t:.2f})')


if __name__ == '__main__':
    main()

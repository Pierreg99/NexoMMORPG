"""NexoMMORPG procedural GLB builder (Blender 4.5 LTS, headless).

Run via tools/build_models.sh, or directly:
  blender --background --factory-startup --python tools/blender/build_models.py -- --repo . [--only id1,id2]

Builds detailed procedural models with embedded photographic PBR surfaces and four
archived blocky variants. Character cloth uses blended skin weights; most hard
parts use rigid weights. Keys in-place animation clips and exports glTF 2.0
binary (.glb, Y-up, meters) into assets/models/. Optionally saves .blend sources.
"""
import argparse
import json
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

TAU = 2 * math.pi


# --------------------------------------------------------------------------- utils
def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h):
    h = h.lstrip('#')
    return tuple(srgb_to_linear(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (1.0,)


MAT_HEX = {}  # material name -> source hex colour (blocky pass derives its 2-colour palette from it)


def make_material(name, color, rough=0.6, metal=0.0, emissive=None, strength=1.0, double_sided=False):
    m = bpy.data.materials.new(name)
    MAT_HEX[m.name] = color
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = hex_rgba(color)
    bsdf.inputs['Roughness'].default_value = rough
    bsdf.inputs['Metallic'].default_value = metal
    if emissive:
        bsdf.inputs['Emission Color'].default_value = hex_rgba(emissive)
        bsdf.inputs['Emission Strength'].default_value = strength
    m.use_backface_culling = not double_sided
    if not BLOCKY:
        from physical_assets import material
        material(m, name)
    return m


def reset_scene(name, fps):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.name = name
    sc.render.fps = fps
    sc.unit_settings.system = 'METRIC'
    sc.unit_settings.scale_length = 1.0
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    return sc


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# --------------------------------------------------------------------------- mesh builder
# --------------------------------------------------------------------------- blocky pass
# style "blocky": the same builder runs, but every primitive becomes one axis-aligned box snapped to a
# 0.1 m grid (world metres, no bevels, flat shading), weighted rigidly to the primitive's bone. Rig, clips
# and sockets stay identical to the original. Materials collapse to 2: "block_main" and "block_accent".
GRID = 0.1
BLOCKY = None   # None, or {'main': [source material names], 'accent_from': name, 'emit': strength}
BLOCKY_FAMILIES = {
    'nexo-humanoid-v1': {'main': ('base', 'trim'), 'main_from': 'base', 'accent_from': 'secondary', 'emit': 0.0},
    'nexo-dragon-v1': {'main': ('hide', 'horn'), 'main_from': 'hide', 'accent_from': 'glow', 'emit': 0.5},
    'nexo-quadruped-v1': {'main': ('hide', 'horn'), 'main_from': 'hide', 'accent_from': 'membrane', 'emit': 0.0},
}


def snap_span(lo, hi):
    """Snap [lo, hi] (metres) to grid units; at least 1 cell, expanded towards the original centre."""
    a, b = round(lo / GRID), round(hi / GRID)
    if b <= a:
        c = (lo + hi) / 2 / GRID
        if abs(c - a) < 1e-6:
            a, b = a - 1, a + 1
        elif c > a:
            b = a + 1
        else:
            a = b - 1
    return a, b


class BlockyBoxes:
    """Collects grid-snapped boxes (in grid units) per Part and drops duplicates / boxes inside same-material boxes."""

    def __init__(self):
        self.items = []

    def add(self, lo, hi, mat_name, bone):
        lo, hi = list(lo), list(hi)
        lo[2] = max(lo[2], 0.0) if lo[2] > -0.05 else lo[2]       # keep feet on the ground plane
        spans = [snap_span(lo[i], hi[i]) for i in range(3)]
        self.items.append((tuple(a for a, _ in spans), tuple(b for _, b in spans), mat_name, bone))

    def boxes(self):
        out = []
        for i, (lo, hi, m, b) in enumerate(self.items):
            inside = False
            for j, (lo2, hi2, m2, b2) in enumerate(self.items):
                if i == j or m2 != m or b2 != b:
                    continue
                if all(lo2[k] <= lo[k] and hi[k] <= hi2[k] for k in range(3)) and ((lo, hi) != (lo2, hi2) or j < i):
                    inside = True
                    break
            if not inside:
                out.append((lo, hi, m, b))
        return out


def blocky_material(src_name):
    """Map a source material to one of the two blocky materials (created once per scene)."""
    fam = BLOCKY
    key = 'block_main' if src_name.split('.')[0] in fam['main'] else 'block_accent'
    m = bpy.data.materials.get(key)
    if m is None:
        if key == 'block_main':
            m = make_material(key, MAT_HEX[fam['main_from']], rough=0.8)
        else:
            c = MAT_HEX[fam['accent_from']]
            m = make_material(key, c, rough=0.6, emissive=c if fam['emit'] else None, strength=fam['emit'])
        from lifelike_details import blocky_surface
        blocky_surface(m,'nexo-humanoid-v1' if fam['main_from']=='base' else 'nexo-dragon-v1')
    return m


def ellipsoid_extent(rot, scale):
    M = Euler(rot).to_matrix()
    return Vector([math.sqrt(sum((M[i][j] * scale[j]) ** 2 for j in range(3))) for i in range(3)])


class Part:
    """Accumulates primitives into one bmesh with rigid per-part bone weights."""

    def __init__(self, name, scale=1.0):
        self.name, self.s = name, scale
        self.bm = bmesh.new()
        self.dl = self.bm.verts.layers.deform.verify()
        self.bm.loops.layers.uv.verify()
        self.mats, self.groups = [], []
        self.blocky = BlockyBoxes() if BLOCKY else None

    def _blk(self, pts, mat, bone):
        """Blocky pass: record the world AABB of the given points (already scaled) as one box."""
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        self.blocky.add(lo, hi, mat.name, bone)

    def V(self, p):
        return Vector(p) * self.s

    def _gi(self, bone):
        if bone not in self.groups:
            self.groups.append(bone)
        return self.groups.index(bone)

    def _mi(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _tag(self, verts, mat, bone, smooth=True):
        gi, mi = self._gi(bone), self._mi(mat)
        faces = set()
        for v in verts:
            v[self.dl][gi] = 1.0
            faces.update(v.link_faces)
        for f in faces:
            f.material_index = mi
            f.smooth = smooth

    def _m(self, loc, rot, scale):
        return Matrix.LocRotScale(self.V(loc), Euler(rot).to_quaternion(), Vector(scale) * self.s)

    def sphere(self, loc, scale, mat, bone, seg=12, rings=7, rot=(0, 0, 0)):
        if self.blocky:
            c, e = self.V(loc), ellipsoid_extent(rot, Vector(scale) * self.s)
            return self._blk([c - e, c + e], mat, bone)
        seg, rings = min(32, max(12, seg * 2)), min(18, max(8, rings * 2))
        r = bmesh.ops.create_uvsphere(self.bm, u_segments=seg, v_segments=rings, radius=1.0,
                                      matrix=self._m(loc, rot, scale), calc_uvs=True)
        self._tag(r['verts'], mat, bone)

    def box(self, loc, size, mat, bone, rot=(0, 0, 0)):
        if self.blocky:
            M = self._m(loc, rot, size)
            return self._blk([M @ Vector((x, y, z)) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)], mat, bone)
        r = bmesh.ops.create_cube(self.bm, size=1.0, matrix=self._m(loc, rot, size), calc_uvs=True)
        self._tag(r['verts'], mat, bone, smooth=False)
        edges = {edge for vertex in r['verts'] for edge in vertex.link_edges}
        bevel = bmesh.ops.bevel(self.bm, geom=list(edges), offset=min(size) * self.s * .075, segments=2, affect='EDGES', clamp_overlap=True)
        verts = {v for face in bevel['faces'] for v in face.verts}
        self._tag(verts, mat, bone, smooth=False)

    def limb(self, p0, p1, r0, r1, mat, bone, seg=8, flat=(1.0, 1.0)):
        """Tapered cylinder from p0 to p1 (r1=0 gives a cone/spike). flat scales X/Y of the cross-section."""
        a, b = self.V(p0), self.V(p1)
        d = b - a
        if self.blocky:
            n = d.normalized()
            ext = lambda r: Vector([r * self.s * math.sqrt(max(0.0, 1 - n[i] ** 2)) for i in range(3)])
            return self._blk([a - ext(r0), a + ext(r0), b - ext(max(r1, 0.0)), b + ext(max(r1, 0.0))], mat, bone)
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        m = Matrix.LocRotScale((a + b) / 2, q, Vector((flat[0], flat[1], 1.0)))
        seg = min(24, max(12, seg * 2))
        r = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=seg,
                                  radius1=r0 * self.s, radius2=max(r1, 0.0) * self.s, depth=d.length,
                                  matrix=m, calc_uvs=True)
        self._tag(r['verts'], mat, bone, smooth=seg > 5)

    def torus(self, loc, R, r, mat, bone, maj=24, mino=6):
        if self.blocky:  # square ring of 4 bars
            c = self.V(loc)
            o, w, h = (R + r) * self.s, max(r * 2 * self.s, GRID), r * self.s
            for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if sx:
                    self._blk([c + Vector((sx * o - w / 2, -o, -h)), c + Vector((sx * o + w / 2, o, h))], mat, bone)
                else:
                    self._blk([c + Vector((-o, sy * o - w / 2, -h)), c + Vector((o, sy * o + w / 2, h))], mat, bone)
            return
        rows = []
        for i in range(maj):
            a = TAU * i / maj
            rows.append([self.bm.verts.new(self.V(loc) + Vector((
                (R + r * math.cos(TAU * j / mino)) * math.cos(a) * self.s,
                (R + r * math.cos(TAU * j / mino)) * math.sin(a) * self.s,
                r * math.sin(TAU * j / mino) * self.s))) for j in range(mino)])
        for i in range(maj):
            for j in range(mino):
                self.bm.faces.new((rows[i][j], rows[(i + 1) % maj][j],
                                   rows[(i + 1) % maj][(j + 1) % mino], rows[i][(j + 1) % mino]))
        self._tag([v for row in rows for v in row], mat, bone)

    def poly(self, pts, weights, mat, smooth=False):
        """Single polygon with explicit per-vertex weights (used for wing membranes)."""
        if self.blocky:  # one slab, rigid to the bone with the largest summed weight
            tot = {}
            for w in weights:
                for k, v in w.items():
                    tot[k] = tot.get(k, 0.0) + v
            return self._blk([self.V(p) for p in pts], mat, max(tot, key=tot.get))
        mi = self._mi(mat)
        vs = []
        for p, w in zip(pts, weights):
            v = self.bm.verts.new(self.V(p))
            for bone, val in w.items():
                v[self.dl][self._gi(bone)] = val
            vs.append(v)
        f = self.bm.faces.new(vs)
        f.material_index = mi
        f.smooth = smooth
        f.normal_update()
        axes = [i for i in range(3) if i != max(range(3), key=lambda i: abs(f.normal[i]))]
        uv = self.bm.loops.layers.uv.verify()
        for loop in f.loops:
            loop[uv].uv = (loop.vert.co[axes[0]] * 3, loop.vert.co[axes[1]] * 3)

    def finish(self, arm):
        if self.blocky:
            for lo, hi, mname, bone in self.blocky.boxes():
                c = Vector([(lo[i] + hi[i]) / 2 * GRID for i in range(3)])
                size = Vector([(hi[i] - lo[i]) * GRID for i in range(3)])
                r = bmesh.ops.create_cube(self.bm, size=1.0, matrix=Matrix.LocRotScale(c, None, size), calc_uvs=True)
                self._tag(r['verts'], blocky_material(mname), bone, smooth=False)
            # no remove_doubles: adjacent boxes share grid corners and must stay separate closed boxes
            return self._finish_mesh(arm)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-6)
        closed = [f for f in self.bm.faces if all(e.is_manifold for e in f.edges)]
        if closed:
            bmesh.ops.recalc_face_normals(self.bm, faces=closed)
        return self._finish_mesh(arm)

    def _finish_mesh(self, arm):
        bmesh.ops.triangulate(self.bm, faces=list(self.bm.faces))
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        if arm is None:  # rigless (static prop): plain mesh, no skin
            return ob
        for g in self.groups:
            ob.vertex_groups.new(name=g)
        # not parented: skinned mesh nodes stay at glTF scene root (validator NODE_SKINNED_MESH_NON_ROOT)
        mod = ob.modifiers.new('Armature', 'ARMATURE')
        mod.object = arm
        return ob


def mirror(p):
    return (-p[0], p[1], p[2])


# --------------------------------------------------------------------------- armature + animation
def build_armature(name, bones, s):
    arm = bpy.data.armatures.new(name + '_rig')
    ob = bpy.data.objects.new(name + '_rig', arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for bname, head, tail, parent in bones:
        eb = arm.edit_bones.new(bname)
        eb.head = Vector(head) * s
        eb.tail = Vector(tail) * s
        eb.roll = 0.0
        eb.use_deform = True
        if parent:
            eb.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    for pb in ob.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    return ob


def add_socket(arm, name, bone, pos, s):
    """Empty node 'socket_*' parented to a bone (attachment point for riders, weapons, cosmetics)."""
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = 'ARROWS'
    e.empty_display_size = 0.1
    bpy.context.scene.collection.objects.link(e)
    e.parent = arm
    e.parent_type = 'BONE'
    e.parent_bone = bone
    bpy.context.view_layer.update()
    e.matrix_world = Matrix.Translation(Vector(pos) * s)
    return e


class Animator:
    """Keys clips from pose functions. Rotations are Euler angles about armature axes
    (X = lateral, Y = forward/facing, Z = up) applied in each bone's rest frame."""

    def __init__(self, arm, s):
        self.arm, self.s = arm, s
        self.M = {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}
        arm.animation_data_create()

    def clip(self, name, frames, fn, step=1):
        ad = self.arm.animation_data
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        ad.action = act
        for f in range(0, frames + 1, step):
            pose = fn(f / frames)
            for pb in self.arm.pose.bones:
                spec = pose.get(pb.name, {})
                M = self.M[pb.name]
                rot = spec.get('rot', (0, 0, 0))
                pb.rotation_quaternion = (M.inverted() @ Euler(rot, 'XYZ').to_matrix() @ M).to_quaternion()
                pb.location = M.inverted() @ (Vector(spec.get('loc', (0, 0, 0))) * self.s)
                pb.keyframe_insert('rotation_quaternion', frame=f + 1, group=pb.name)
                pb.keyframe_insert('location', frame=f + 1, group=pb.name)
        track = ad.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, act)
        track.mute = True
        ad.action = None
        for pb in self.arm.pose.bones:
            pb.rotation_quaternion = (1, 0, 0, 0)
            pb.location = (0, 0, 0)


def R(x=0.0, y=0.0, z=0.0):
    return {'rot': (x, y, z)}


def RL(rot=(0, 0, 0), loc=(0, 0, 0)):
    return {'rot': rot, 'loc': loc}


# --------------------------------------------------------------------------- humanoid
HUMANOID_BONES = [
    ('root', (0, 0, 0), (0, 0.25, 0), None),
    ('pelvis', (0, 0, 0.95), (0, 0, 1.05), 'root'),
    ('spine', (0, 0, 1.05), (0, 0, 1.25), 'pelvis'),
    ('chest', (0, 0, 1.25), (0, 0, 1.45), 'spine'),
    ('neck', (0, 0, 1.45), (0, 0, 1.56), 'chest'),
    ('head', (0, 0, 1.56), (0, 0, 1.8), 'neck'),
]
for side, sx in (('l', -1), ('r', 1)):
    HUMANOID_BONES += [
        (f'shoulder_{side}', (0.04 * sx, 0, 1.42), (0.18 * sx, 0, 1.42), 'chest'),
        (f'upperarm_{side}', (0.18 * sx, 0, 1.42), (0.36 * sx, 0, 1.18), f'shoulder_{side}'),
        (f'lowerarm_{side}', (0.36 * sx, 0, 1.18), (0.52 * sx, 0, 0.97), f'upperarm_{side}'),
        (f'hand_{side}', (0.52 * sx, 0, 0.97), (0.58 * sx, 0, 0.89), f'lowerarm_{side}'),
        (f'thigh_{side}', (0.1 * sx, 0, 0.95), (0.1 * sx, 0, 0.52), 'pelvis'),
        (f'calf_{side}', (0.1 * sx, 0, 0.52), (0.1 * sx, 0, 0.09), f'thigh_{side}'),
        (f'foot_{side}', (0.1 * sx, 0, 0.09), (0.1 * sx, 0.16, 0.02), f'calf_{side}'),
    ]


def build_humanoid(model, cfg, repo):
    skins = json.load(open(os.path.join(repo, 'data/character-skins.json')))['skins']
    skin = next(sk for sk in skins if sk['id'] == model.get('skin', 'nexus'))
    c = skin['colors']
    base = make_material('base' if BLOCKY else 'steel armor', c['base'], rough=0.55)
    sec = make_material('secondary' if BLOCKY else 'navy fabric', c['secondary'], rough=0.7)
    trim = make_material('trim' if BLOCKY else 'gold trim', c['trim'], rough=0.45, metal=0.1)
    glow = make_material('glow', c['glow'], rough=0.3, emissive=c['glow'], strength=1.0 if BLOCKY else .2)
    s = model.get('heightMeters', 1.8) / 1.8
    arm = build_armature(model['id'], HUMANOID_BONES, s)

    from character_geometry import armored_parts
    for part in armored_parts(Part, {'armor':base,'cloth':sec,'trim':trim,'glass':glow,'visor':sec},scale=s):
        part.finish(arm)

    arm['rigFamily'] = 'nexo-humanoid-v1'
    add_socket(arm, 'socket_head', 'head', (0, 0, 1.82), s)
    add_socket(arm, 'socket_hand_l', 'hand_l', (-0.56, 0, 0.92), s)
    add_socket(arm, 'socket_hand_r', 'hand_r', (0.56, 0, 0.92), s)
    add_socket(arm, 'socket_back', 'chest', (0, -0.2, 1.32), s)
    arm['facing'] = '-Z'
    arm['bindPose'] = 'A-pose, arms ~50deg down'
    an = Animator(arm, s)

    def idle(t):
        b = math.sin(TAU * t)
        return {'chest': R(0.03 * b), 'spine': R(0.01 * b), 'head': R(-0.02 * b, 0, 0.06 * math.sin(TAU * t + 1)),
                'upperarm_l': R(0.03 * b, 0.06), 'upperarm_r': R(0.03 * b, -0.06),
                'lowerarm_l': R(0.15), 'lowerarm_r': R(0.15),
                'pelvis': RL(loc=(0, 0, -0.006 * (1 - math.cos(TAU * t))))}

    def gait(amp_leg, amp_arm, knee, elbow, lean, bob):
        def fn(t):
            sn, cs = math.sin(TAU * t), math.cos(TAU * t)
            return {
                'thigh_l': R(amp_leg * sn), 'thigh_r': R(-amp_leg * sn),
                'calf_l': R(-knee * max(0.0, cs) - 0.08), 'calf_r': R(-knee * max(0.0, -cs) - 0.08),
                'foot_l': R(0.2 * max(0.0, -sn)), 'foot_r': R(0.2 * max(0.0, sn)),
                'upperarm_l': R(-amp_arm * sn), 'upperarm_r': R(amp_arm * sn),
                'lowerarm_l': R(elbow), 'lowerarm_r': R(elbow),
                'spine': R(lean, 0, 0.06 * sn), 'chest': R(0, 0, -0.12 * sn),
                'head': R(-lean * 0.8),
                'pelvis': RL((0, 0, 0.08 * sn), (0, 0, -bob * (0.5 + 0.5 * math.cos(2 * TAU * t)))),
            }
        return fn

    an.clip('Idle', 90, idle, step=3)
    an.clip('Walk', 32, gait(0.45, 0.4, 0.75, 0.25, -0.04, 0.025), step=2)
    an.clip('Run', 20, gait(0.8, 0.8, 1.4, 1.3, -0.25, 0.05), step=1)
    return arm


# --------------------------------------------------------------------------- dragon
def dragon_bones(wings=True):
    b = [
        ('root', (0, 0, 0), (0, 0.5, 0), None),
        ('pelvis', (0, -0.4, 1.0), (0, 0.0, 1.05), 'root'),
        ('spine', (0, 0.0, 1.05), (0, 0.4, 1.1), 'pelvis'),
        ('chest', (0, 0.4, 1.1), (0, 0.8, 1.2), 'spine'),
        ('neck_01', (0, 0.8, 1.2), (0, 1.05, 1.5), 'chest'),
        ('neck_02', (0, 1.05, 1.5), (0, 1.25, 1.8), 'neck_01'),
        ('head', (0, 1.25, 1.8), (0, 1.65, 1.8), 'neck_02'),
        ('jaw', (0, 1.3, 1.72), (0, 1.62, 1.66), 'head'),
        ('tail_01', (0, -0.4, 1.0), (0, -0.9, 0.9), 'pelvis'),
        ('tail_02', (0, -0.9, 0.9), (0, -1.4, 0.75), 'tail_01'),
        ('tail_03', (0, -1.4, 0.75), (0, -1.9, 0.6), 'tail_02'),
        ('tail_04', (0, -1.9, 0.6), (0, -2.4, 0.5), 'tail_03'),
    ]
    for side, sx in (('l', -1), ('r', 1)):
        b += [
            (f'upperarm_{side}', (0.3 * sx, 0.62, 1.0), (0.36 * sx, 0.68, 0.55), 'chest'),
            (f'forearm_{side}', (0.36 * sx, 0.68, 0.55), (0.36 * sx, 0.62, 0.12), f'upperarm_{side}'),
            (f'hand_{side}', (0.36 * sx, 0.62, 0.12), (0.36 * sx, 0.82, 0.03), f'forearm_{side}'),
            (f'thigh_{side}', (0.32 * sx, -0.3, 0.95), (0.38 * sx, -0.12, 0.5), 'pelvis'),
            (f'shin_{side}', (0.38 * sx, -0.12, 0.5), (0.38 * sx, -0.32, 0.12), f'thigh_{side}'),
            (f'foot_{side}', (0.38 * sx, -0.32, 0.12), (0.38 * sx, -0.12, 0.03), f'shin_{side}'),
        ]
        if wings:
            b += [
                (f'wing_upper_{side}', (0.22 * sx, 0.55, 1.35), (1.1 * sx, 0.45, 1.65), 'chest'),
                (f'wing_fore_{side}', (1.1 * sx, 0.45, 1.65), (2.1 * sx, 0.15, 1.5), f'wing_upper_{side}'),
            ]
    return b


def dragon_palette(creature):
    cols = creature['colors']
    body = cols[0]
    belly = cols[1]
    horn = cols[2] if len(cols) > 2 else cols[1]
    glowc = cols[3] if len(cols) > 3 else cols[1]
    # dark-bodied creatures: use the bright accent for the membrane/glow
    return body, belly, horn, glowc


def build_dragon(model, cfg, creature):
    s, bulk = model.get('scale', 1.0), model.get('bulk', 1.0)
    body_c, belly_c, horn_c, glow_c = dragon_palette(creature)
    mbody = make_material('hide', body_c, rough=0.65)
    mbelly = make_material('membrane', belly_c, rough=0.6, double_sided=True)
    mhorn = make_material('horn', horn_c, rough=0.35, metal=0.15)
    mglow = make_material('glow', glow_c, rough=0.3, emissive=glow_c, strength=1.0 if BLOCKY else .55)
    winged = model['rig'] == 'nexo-dragon-v1'
    arm = build_armature(model['id'], dragon_bones(winged), s)
    B = bulk

    body = Part('body', s)
    body.sphere((0, -0.2, 1.0), (0.34 * B, 0.48, 0.33 * B), mbody, 'pelvis', seg=14, rings=8)
    body.sphere((0, 0.3, 1.07), (0.38 * B, 0.42, 0.36 * B), mbody, 'spine', seg=14, rings=8)
    body.sphere((0, 0.68, 1.15), (0.34 * B, 0.3, 0.34 * B), mbody, 'chest', seg=14, rings=8)
    body.sphere((0, 0.35, 0.86), (0.25 * B, 0.45, 0.12), mbelly, 'spine', seg=12, rings=6)
    body.limb((0, 0.8, 1.2), (0, 1.07, 1.52), 0.2 * B, 0.15, mbody, 'neck_01', seg=10)
    body.limb((0, 1.05, 1.5), (0, 1.27, 1.82), 0.15, 0.12, mbody, 'neck_02', seg=10)
    body.sphere((0, 1.36, 1.84), (0.16, 0.2, 0.14), mbody, 'head', seg=12, rings=7)
    body.limb((0, 1.4, 1.82), (0, 1.72, 1.78), 0.11, 0.06, mbody, 'head', seg=8, flat=(1.1, 0.7))
    body.limb((0, 1.35, 1.72), (0, 1.66, 1.68), 0.08, 0.04, mbelly, 'jaw', seg=8, flat=(1.1, 0.5))
    tail = [((0, -0.4, 1.0), 0.25 * B), ((0, -0.9, 0.9), 0.18 * B), ((0, -1.4, 0.75), 0.12 * B),
            ((0, -1.9, 0.6), 0.07 * B), ((0, -2.4, 0.5), 0.02)]
    for i in range(4):
        body.limb(tail[i][0], tail[i + 1][0], tail[i][1], tail[i + 1][1], mbody, f'tail_0{i + 1}', seg=10)
    for side, sx in (('l', -1), ('r', 1)):
        body.limb((0.3 * sx, 0.62, 1.05), (0.36 * sx, 0.68, 0.55), 0.13 * B, 0.09 * B, mbody, f'upperarm_{side}')
        body.limb((0.36 * sx, 0.68, 0.55), (0.36 * sx, 0.62, 0.12), 0.085 * B, 0.07 * B, mbody, f'forearm_{side}')
        body.sphere((0.36 * sx, 0.7, 0.07), (0.1 * B, 0.14, 0.07), mbody, f'hand_{side}', seg=10, rings=5)
        body.limb((0.32 * sx, -0.3, 1.0), (0.38 * sx, -0.12, 0.5), 0.17 * B, 0.11 * B, mbody, f'thigh_{side}')
        body.limb((0.38 * sx, -0.12, 0.5), (0.38 * sx, -0.32, 0.12), 0.1 * B, 0.075 * B, mbody, f'shin_{side}')
        body.sphere((0.38 * sx, -0.22, 0.07), (0.11 * B, 0.15, 0.07), mbody, f'foot_{side}', seg=10, rings=5)

    acc = Part('accents', s)
    for side, sx in (('l', -1), ('r', 1)):
        acc.sphere((0.1 * sx, 1.5, 1.88), (0.035, 0.03, 0.025), mglow, 'head', seg=8, rings=5)   # eyes
        for k in (-1, 0, 1):
            acc.limb((0.36 * sx + 0.05 * k, 0.78, 0.05), (0.36 * sx + 0.06 * k, 0.9, 0.02), 0.025, 0.0, mhorn, f'hand_{side}', seg=5)
            acc.limb((0.38 * sx + 0.05 * k, -0.1, 0.05), (0.38 * sx + 0.06 * k, -0.02, 0.02), 0.025, 0.0, mhorn, f'foot_{side}', seg=5)
        hs = model.get('horns', 'curved')
        if hs == 'curved':
            acc.limb((0.09 * sx, 1.28, 1.92), (0.16 * sx, 1.08, 2.15), 0.045, 0.0, mhorn, 'head', seg=6)
        elif hs == 'crystal':
            for k, (dy, dz, ln) in enumerate(((0.0, 0.0, 0.32), (0.08, -0.03, 0.2), (-0.08, 0.02, 0.24))):
                acc.limb((0.08 * sx, 1.3 + dy, 1.9 + dz), (0.2 * sx, 1.2 + dy, 1.9 + dz + ln), 0.05, 0.0, mhorn, 'head', seg=4)
        elif hs == 'fins':
            acc.limb((0.12 * sx, 1.3, 1.85), (0.3 * sx, 1.1, 1.98), 0.08, 0.0, mbelly, 'head', seg=6, flat=(0.25, 1.0))
        elif hs == 'antler':
            acc.limb((0.08 * sx, 1.3, 1.92), (0.18 * sx, 1.22, 2.18), 0.03, 0.015, mhorn, 'head', seg=5)
            acc.limb((0.13 * sx, 1.26, 2.05), (0.28 * sx, 1.32, 2.2), 0.02, 0.0, mhorn, 'head', seg=5)
            acc.limb((0.17 * sx, 1.22, 2.15), (0.16 * sx, 1.08, 2.3), 0.018, 0.0, mhorn, 'head', seg=5)
        elif hs == 'spikes':
            for k in range(3):
                acc.limb((0.08 * sx, 1.3 - 0.06 * k, 1.9 - 0.02 * k), (0.2 * sx, 1.12 - 0.08 * k, 2.08 - 0.06 * k), 0.035, 0.0, mhorn, 'head', seg=5)
        elif hs == 'bolt':
            acc.limb((0.08 * sx, 1.3, 1.92), (0.15 * sx, 1.2, 2.06), 0.035, 0.02, mglow, 'head', seg=4)
            acc.limb((0.15 * sx, 1.2, 2.06), (0.12 * sx, 1.05, 2.22), 0.02, 0.0, mglow, 'head', seg=4)
        elif hs == 'crown':
            for k in range(4):
                a = -0.5 + k * 0.33
                acc.limb((0.1 * sx * (1 - 0.2 * k), 1.32 - 0.05 * k, 1.92), (0.22 * sx * (1 - 0.15 * k), 1.18 - 0.08 * k, 2.15 + 0.06 * k), 0.035, 0.0, mhorn, 'head', seg=5)
        elif hs == 'stubby':
            acc.limb((0.09 * sx, 1.3, 1.9), (0.13 * sx, 1.22, 2.0), 0.06, 0.02, mhorn, 'head', seg=6)

    # dorsal decorations along spine/tail
    back = model.get('back', 'spikes')
    ridge = [('chest', 0.7, 1.47), ('spine', 0.3, 1.42), ('pelvis', -0.15, 1.32), ('tail_01', -0.65, 1.13),
             ('tail_02', -1.15, 0.94), ('tail_03', -1.65, 0.74), ('tail_04', -2.1, 0.6)]
    for i, (bone, y, z) in enumerate(ridge):
        h = (0.22 if i < 3 else 0.16 - 0.02 * (i - 3)) * B
        if back == 'spikes':
            acc.limb((0, y, z - 0.03), (0, y - 0.1, z + h), 0.06, 0.0, mglow if i % 2 else mhorn, bone, seg=4, flat=(0.4, 1.0))
        elif back == 'crystal':
            acc.limb((0, y, z - 0.03), (0.04 * (i % 2 * 2 - 1), y - 0.04, z + h * 1.2), 0.07, 0.0, mhorn, bone, seg=4)
        elif back == 'fins':
            acc.limb((0, y, z - 0.03), (0, y - 0.18, z + h * 0.8), 0.12, 0.0, mbelly, bone, seg=6, flat=(0.15, 1.0))
        elif back == 'leaves':
            acc.sphere((0, y, z + h * 0.3), (0.03, 0.12, h * 0.5), mglow if i % 2 else mhorn, bone, seg=6, rings=4, rot=(-0.4, 0, 0))
        elif back == 'bolt':
            acc.limb((0, y, z - 0.03), (0, y - 0.12, z + h), 0.05, 0.0, mglow, bone, seg=4, flat=(0.3, 1.0))
        elif back == 'plates':
            acc.box((0, y, z + 0.02), (0.22 * B, 0.2, 0.08), mhorn, bone, rot=(0.25, 0, 0))
        elif back == 'stars':
            acc.sphere((0, y, z + h * 0.4), (0.05, 0.05, 0.05), mglow, bone, seg=6, rings=4)
    if back == 'stars':  # floating halo for the astral boss
        acc.torus((0, 1.3, 2.25), 0.22, 0.015, mglow, 'head', maj=24, mino=4)

    wings = Part('wings', s)
    for side, sx in ((('l', -1), ('r', 1)) if winged else ()):
        u, f = f'wing_upper_{side}', f'wing_fore_{side}'
        root, elbow, tip = (0.22 * sx, 0.55, 1.35), (1.1 * sx, 0.45, 1.65), (2.1 * sx, 0.15, 1.5)
        wings.limb(root, elbow, 0.06, 0.045, mbody, u, seg=6)
        wings.limb(elbow, tip, 0.045, 0.0, mhorn, f, seg=6)
        trail_in, trail_mid, trail_out = (0.25 * sx, -0.15, 1.2), (1.0 * sx, -0.35, 1.25), (1.7 * sx, -0.15, 1.3)
        if BLOCKY:
            wings.poly([root, elbow, trail_mid, trail_in], [{u: 1}, {u: 0.5, f: 0.5}, {u: 0.6, f: 0.4}, {u: 1}], mbelly)
            wings.poly([elbow, tip, trail_out, trail_mid], [{u: 0.5, f: 0.5}, {f: 1}, {f: 1}, {u: 0.6, f: 0.4}], mbelly)
        else:
            # Cambered, scalloped membrane with continuous existing upper/fore-wing weights.
            for panel,(a,b,c,d) in enumerate([(root,elbow,trail_mid,trail_in),(elbow,tip,trail_out,trail_mid)]):
                for row in range(6):
                    for col in range(8):
                        points=[];weights=[]
                        for rr,cc in [(row,col),(row,col+1),(row+1,col+1),(row+1,col)]:
                            along,across=cc/8,rr/6
                            leading=Vector(a).lerp(Vector(b),along)
                            trailing=Vector(d).lerp(Vector(c),along)
                            point=leading.lerp(trailing,across)
                            point.z+=.045*math.sin(math.pi*along)*math.sin(math.pi*across)
                            point.y+=.045*math.sin(along*math.pi*4)**2*across**6
                            fw=.5*along*(1-.2*across) if panel==0 else .5+.5*along-.1*across*(1-along)
                            points.append(tuple(point));weights.append({u:1-fw,f:fw})
                        wings.poly(points,weights,mbelly,smooth=True)
        wings.limb(elbow, trail_mid, 0.02, 0.0, mhorn, f, seg=4)
        wings.limb(elbow, trail_out, 0.02, 0.0, mhorn, f, seg=4)

    parts = [body, acc] + ([wings] if winged else [])
    if model.get('saddle'):
        saddle = Part('saddle', s)
        saddle.box((0, 0.25, 1.4 * (0.5 + 0.5 * B)), (0.42 * B, 0.5, 0.08), mhorn, 'spine', rot=(0.06, 0, 0))
        saddle.box((0, 0.48, 1.47 * (0.5 + 0.5 * B)), (0.3 * B, 0.08, 0.14), mhorn, 'spine')
        saddle.box((0, 0.27, 1.43 * (0.5 + 0.5 * B)), (0.36 * B, 0.36, 0.05), mglow, 'spine', rot=(0.06, 0, 0))
        for sx in (-1, 1):
            saddle.box((0.39 * B * sx, 0.25, 1.1), (0.03, 0.08, 0.55), mbelly, 'spine')
        parts.append(saddle)
    else:
        saddle = None
    for p in parts:
        p.finish(arm)
    if not BLOCKY:
        from physical_assets import dragon_details
        dragon_details(Part, arm, s, B, (mbody, mhorn, mglow))
    arm['rigFamily'] = model['rig']
    arm['facing'] = '-Z'
    arm['element'] = creature['element']
    add_socket(arm, 'socket_head', 'head', (0, 1.45, 2.0), s)
    add_socket(arm, 'socket_saddle', 'spine', (0, 0.25, (1.45 if saddle else 1.43) * (0.5 + 0.5 * B) + 0.03), s)
    animate_quadruped(Animator(arm, s), creature, winged)
    return arm


def folded_wings(k=1.0, extra=0.0):
    return {'wing_upper_l': R(0, 0.9 * k + extra, 0.5 * k), 'wing_fore_l': R(0, -1.2 * k, 2.0 * k),
            'wing_upper_r': R(0, -0.9 * k - extra, -0.5 * k), 'wing_fore_r': R(0, 1.2 * k, -2.0 * k)}


def tail_wave(t, amp, yaw=True, phase=0.6, prefix='tail_0', n=4):
    out = {}
    for i in range(n):
        v = amp * math.sin(TAU * t - phase * (i + 1))
        out[f'{prefix}{i + 1}'] = R(0, 0, v) if yaw else R(v)
    return out


def animate_quadruped(an, creature, winged=True):
    def idle(t):
        b = math.sin(TAU * t)
        p = {'chest': R(0.03 * b), 'spine': R(-0.015 * b), 'neck_01': R(-0.04 * b), 'neck_02': R(0.03 * b),
             'head': R(0.05 * math.sin(TAU * t + 0.8), 0, 0.08 * math.sin(TAU * t * 1)), 'jaw': R(-0.04 * max(0.0, b))}
        p.update(folded_wings(1.0, 0.05 * b))
        p.update(tail_wave(t, 0.12))
        return p

    def gait(freq_amp, knee, bob, gallop=False, wing_k=1.0):
        def fn(t):
            ph = {'l_f': 0.0, 'r_h': 0.0, 'r_f': 0.5, 'l_h': 0.5}
            if gallop:
                ph = {'l_f': 0.0, 'r_f': 0.1, 'l_h': 0.5, 'r_h': 0.6}
            p = {}
            for side in ('l', 'r'):
                a = TAU * (t + ph[f'{side}_f'])
                p[f'upperarm_{side}'] = R(freq_amp * math.sin(a))
                p[f'forearm_{side}'] = R(-knee * max(0.0, math.cos(a)))
                p[f'hand_{side}'] = R(0.3 * max(0.0, -math.sin(a)))
                a = TAU * (t + ph[f'{side}_h'])
                p[f'thigh_{side}'] = R(freq_amp * math.sin(a))
                p[f'shin_{side}'] = R(knee * max(0.0, math.cos(a)))
                p[f'foot_{side}'] = R(-0.25 * max(0.0, -math.sin(a)))
            flex = 0.08 * math.sin(TAU * t) if gallop else 0.0
            p['spine'] = R(flex, 0, 0.04 * math.sin(TAU * t))
            p['chest'] = R(-flex, 0, -0.05 * math.sin(TAU * t))
            p['neck_01'] = R(0.06 * math.sin(2 * TAU * t))
            p['head'] = R(-0.06 * math.sin(2 * TAU * t))
            p['pelvis'] = RL((0, 0, 0.03 * math.sin(TAU * t)), (0, 0, -bob * (0.5 + 0.5 * math.cos(2 * TAU * t))))
            p.update(folded_wings(wing_k))
            p.update(tail_wave(t, 0.18 if not gallop else 0.1))
            return p
        return fn

    def fly(t):
        a = TAU * t
        flap = math.sin(a)
        p = {'root': RL((-0.12, 0, 0), (0, 0, 1.2 + 0.12 * math.sin(a - 1.2))),
             'wing_upper_l': R(0, 0.15 + 0.75 * flap, 0), 'wing_fore_l': R(0, 0.45 * math.sin(a - 0.6), 0),
             'wing_upper_r': R(0, -0.15 - 0.75 * flap, 0), 'wing_fore_r': R(0, -0.45 * math.sin(a - 0.6), 0),
             'neck_01': R(-0.15), 'neck_02': R(0.05), 'head': R(0.15 + 0.03 * flap)}
        for side in ('l', 'r'):
            p[f'upperarm_{side}'] = R(-0.9)
            p[f'forearm_{side}'] = R(1.2)
            p[f'thigh_{side}'] = R(-1.0)
            p[f'shin_{side}'] = R(0.6)
        p.update(tail_wave(t, 0.08, yaw=False, phase=0.8))
        return p

    def attack(t):
        wind = ease(t / 0.35) * (1 - ease((t - 0.35) / 0.2))
        strike = ease((t - 0.35) / 0.15) * (1 - ease((t - 0.7) / 0.3))
        p = {'chest': R(0.25 * wind - 0.1 * strike), 'neck_01': R(0.35 * wind - 0.55 * strike),
             'neck_02': R(0.2 * wind - 0.25 * strike), 'head': R(0.15 * wind + 0.2 * strike),
             'jaw': R(-0.6 * strike), 'pelvis': RL(loc=(0, -0.05 * wind + 0.12 * strike, 0))}
        p.update(folded_wings(1.0 - 0.6 * wind - 0.4 * strike))
        p.update(tail_wave(t, 0.2 * (wind + strike)))
        return p

    def hit(t):
        k = math.sin(math.pi * min(1.0, t / 0.35)) * (1 - ease((t - 0.35) / 0.65))
        p = {'chest': R(0.18 * k, 0, 0.1 * k), 'neck_01': R(0.3 * k), 'head': R(0.25 * k, 0, -0.2 * k),
             'jaw': R(-0.3 * k), 'pelvis': RL(loc=(0, -0.08 * k, 0))}
        p.update(folded_wings(1.0 - 0.3 * k))
        p.update(tail_wave(0.25, 0.25 * k))
        return p

    def death(t):
        k = ease(t / 0.8)
        p = {'root': RL((0, 0.9 * k, 0), (0.15 * k, 0, -0.45 * k)), 'neck_01': R(-0.4 * k, 0, 0.3 * k),
             'neck_02': R(-0.2 * k), 'head': R(-0.2 * k), 'jaw': R(-0.25 * k)}
        for side in ('l', 'r'):
            p[f'upperarm_{side}'] = R(0.5 * k)
            p[f'forearm_{side}'] = R(-0.6 * k)
            p[f'thigh_{side}'] = R(-0.4 * k)
            p[f'shin_{side}'] = R(0.6 * k)
        p.update(folded_wings(1.0 - 0.5 * k))
        for i in range(4):
            p[f'tail_0{i + 1}'] = R(-0.05 * k, 0, 0.15 * k)
        return p

    an.clip('Idle', 90, idle, step=3)
    an.clip('Walk', 36, gait(0.35, 0.5, 0.03), step=2)
    an.clip('Run', 20, gait(0.6, 0.9, 0.08, gallop=True, wing_k=0.8), step=1)
    def jump(t):
        crouch = ease(t / 0.2) * (1 - ease((t - 0.2) / 0.1)) + ease((t - 0.8) / 0.08) * (1 - ease((t - 0.88) / 0.12))
        air = math.sin(math.pi * min(1.0, max(0.0, (t - 0.25) / 0.55)))
        p = {'root': RL((-0.15 * air * math.cos(math.pi * (t - 0.25) / 0.55), 0, 0), (0, 0.0, 0.65 * air - 0.18 * crouch)),
             'neck_01': R(-0.2 * air + 0.15 * crouch), 'head': R(0.15 * air)}
        for side in ('l', 'r'):
            p[f'upperarm_{side}'] = R(0.5 * crouch - 0.7 * air)
            p[f'forearm_{side}'] = R(-0.9 * crouch + 1.0 * air)
            p[f'thigh_{side}'] = R(-0.6 * crouch + 0.6 * air)
            p[f'shin_{side}'] = R(0.9 * crouch - 0.9 * air)
        for i in range(4):
            p[f'tail_0{i + 1}'] = R(0.12 * air - 0.05 * crouch)
        return p

    if winged:
        an.clip('Fly', 24, fly, step=1)
    else:
        an.clip('Jump', 30, jump, step=1)
    an.clip('Attack_A', 30, attack, step=1)
    an.clip('Hit', 15, hit, step=1)
    an.clip('Death', 45, death, step=1)


# --------------------------------------------------------------------------- phoenix
def phoenix_bones():
    b = [
        ('root', (0, 0, 0), (0, 0.4, 0), None),
        ('pelvis', (0, -0.1, 0.95), (0, 0.05, 1.05), 'root'),
        ('spine', (0, 0.05, 1.05), (0, 0.2, 1.25), 'pelvis'),
        ('chest', (0, 0.2, 1.25), (0, 0.3, 1.45), 'spine'),
        ('neck', (0, 0.3, 1.45), (0, 0.38, 1.7), 'chest'),
        ('head', (0, 0.38, 1.7), (0, 0.58, 1.78), 'neck'),
        ('beak', (0, 0.55, 1.75), (0, 0.75, 1.7), 'head'),
        ('tail_01', (0, -0.1, 0.95), (0, -0.6, 0.75), 'pelvis'),
        ('tail_02', (0, -0.6, 0.75), (0, -1.3, 0.55), 'tail_01'),
    ]
    for side, sx in (('l', -1), ('r', 1)):
        b += [
            (f'thigh_{side}', (0.15 * sx, 0.0, 0.95), (0.17 * sx, 0.12, 0.55), 'pelvis'),
            (f'shin_{side}', (0.17 * sx, 0.12, 0.55), (0.17 * sx, -0.02, 0.1), f'thigh_{side}'),
            (f'foot_{side}', (0.17 * sx, -0.02, 0.1), (0.17 * sx, 0.16, 0.02), f'shin_{side}'),
            (f'wing_upper_{side}', (0.18 * sx, 0.25, 1.35), (0.75 * sx, 0.2, 1.5), 'chest'),
            (f'wing_fore_{side}', (0.75 * sx, 0.2, 1.5), (1.35 * sx, 0.1, 1.5), f'wing_upper_{side}'),
            (f'wing_tip_{side}', (1.35 * sx, 0.1, 1.5), (1.9 * sx, -0.05, 1.45), f'wing_fore_{side}'),
        ]
    return b


def build_phoenix(model, cfg, creature):
    s = model.get('scale', 1.0)
    cols = creature['colors']
    mbody = make_material('plumage', cols[0], rough=0.7)
    mfeather = make_material('feather', cols[2], rough=0.5, double_sided=True)
    mbeak = make_material('beak', '#f2c46d', rough=0.4, metal=0.1)
    mglow = make_material('soulfire', cols[1], rough=0.3, emissive=cols[1], strength=.45, double_sided=True)
    arm = build_armature(model['id'], phoenix_bones(), s)

    body = Part('body', s)
    body.sphere((0, 0.0, 1.05), (0.24, 0.3, 0.22), mbody, 'pelvis', seg=14, rings=8)
    body.sphere((0, 0.18, 1.27), (0.25, 0.24, 0.25), mbody, 'chest', seg=14, rings=8)
    body.sphere((0, 0.27, 1.2), (0.17, 0.14, 0.2), mglow, 'chest', seg=10, rings=6)   # glowing breast
    body.limb((0, 0.28, 1.4), (0, 0.38, 1.7), 0.12, 0.08, mbody, 'neck', seg=10)
    body.sphere((0, 0.45, 1.76), (0.11, 0.13, 0.11), mbody, 'head', seg=12, rings=7)
    body.limb((0, 0.53, 1.75), (0, 0.75, 1.68), 0.045, 0.0, mbeak, 'beak', seg=8, flat=(0.8, 1.0))
    for side, sx in (('l', -1), ('r', 1)):
        body.limb((0.15 * sx, 0.0, 1.0), (0.17 * sx, 0.12, 0.55), 0.08, 0.05, mbody, f'thigh_{side}')
        body.limb((0.17 * sx, 0.12, 0.55), (0.17 * sx, -0.02, 0.1), 0.03, 0.025, mbeak, f'shin_{side}', seg=6)
        for k in (-1, 0, 1):
            body.limb((0.17 * sx, -0.02, 0.06), (0.17 * sx + 0.06 * k, 0.16, 0.02), 0.02, 0.008, mbeak, f'foot_{side}', seg=5)
        body.limb((0.17 * sx, -0.02, 0.06), (0.17 * sx, -0.12, 0.02), 0.015, 0.005, mbeak, f'foot_{side}', seg=5)

    acc = Part('accents', s)
    for side, sx in (('l', -1), ('r', 1)):
        acc.sphere((0.08 * sx, 0.53, 1.8), (0.025, 0.02, 0.02), mglow, 'head', seg=8, rings=5)
    for k in range(5):  # crest of soulfire plumes
        acc.limb((0, 0.42 - 0.05 * k, 1.84), (0.0, 0.3 - 0.09 * k, 2.05 + 0.03 * k - 0.02 * k * k), 0.03, 0.0, mglow, 'head', seg=4, flat=(0.4, 1.0))
    for k in range(7):  # long tail plumes
        a = (k - 3) * 0.12
        acc.limb((0, -0.55, 0.78), (math.sin(a) * 1.0, -0.55 - math.cos(a) * 1.0, 0.5 + 0.05 * abs(k - 3)), 0.06, 0.01,
                 mglow if k % 2 else mfeather, 'tail_02', seg=4, flat=(1.0, 0.2))
    for k in range(5):
        a = (k - 2) * 0.2
        acc.limb((0, -0.1, 0.95), (math.sin(a) * 0.55, -0.1 - math.cos(a) * 0.55, 0.78), 0.06, 0.02, mfeather, 'tail_01', seg=4, flat=(1.0, 0.2))

    wings = Part('wings', s)
    for side, sx in (('l', -1), ('r', 1)):
        u, f, tp = f'wing_upper_{side}', f'wing_fore_{side}', f'wing_tip_{side}'
        pts = [(0.18 * sx, 0.25, 1.35), (0.75 * sx, 0.2, 1.5), (1.35 * sx, 0.1, 1.5), (1.9 * sx, -0.05, 1.45)]
        wings.limb(pts[0], pts[1], 0.05, 0.04, mbody, u, seg=6)
        wings.limb(pts[1], pts[2], 0.04, 0.03, mbody, f, seg=6)
        wings.limb(pts[2], pts[3], 0.03, 0.0, mbody, tp, seg=6)
        # primary/secondary feathers: flattened spikes hanging back from each bone
        for bone, (a, b), n, ln, m in ((u, (pts[0], pts[1]), 4, 0.45, mfeather), (f, (pts[1], pts[2]), 4, 0.6, mglow),
                                       (tp, (pts[2], pts[3]), 4, 0.7, mfeather)):
            for i in range(n):
                t = (i + 0.5) / n
                base = Vector(a).lerp(Vector(b), t)
                end = base + Vector((0.12 * sx * t, -ln, -0.05))
                wings.limb(tuple(base), tuple(end), 0.09, 0.02, m, bone, seg=4, flat=(1.0, 0.12))

    for p in (body, acc, wings):
        p.finish(arm)
    from lifelike_details import phoenix_details
    phoenix_details(Part,arm,s,(mbody,mfeather))
    arm['rigFamily'] = 'nexo-phoenix-v1'
    add_socket(arm, 'socket_head', 'head', (0, 0.45, 1.88), s)
    add_socket(arm, 'socket_saddle', 'chest', (0, 0.05, 1.33), s)
    arm['facing'] = '-Z'
    arm['element'] = creature['element']
    animate_bird(Animator(arm, s))
    return arm


def animate_bird(an):
    def wings(up, fore, tip):
        return {'wing_upper_l': R(0, up, 0), 'wing_fore_l': R(0, fore, 0), 'wing_tip_l': R(0, tip, 0),
                'wing_upper_r': R(0, -up, 0), 'wing_fore_r': R(0, -fore, 0), 'wing_tip_r': R(0, -tip, 0)}

    def folded(k=1.0):
        return {'wing_upper_l': R(0, -0.6 * k, 0.9 * k), 'wing_fore_l': R(0, 0.3 * k, 2.2 * k), 'wing_tip_l': R(0, 0, -0.6 * k),
                'wing_upper_r': R(0, 0.6 * k, -0.9 * k), 'wing_fore_r': R(0, -0.3 * k, -2.2 * k), 'wing_tip_r': R(0, 0, 0.6 * k)}

    def idle(t):
        b = math.sin(TAU * t)
        p = {'chest': R(0.04 * b), 'neck': R(-0.04 * b), 'head': R(0.05 * b, 0, 0.15 * math.sin(TAU * t + 2)),
             'tail_01': R(0.04 * b), 'tail_02': R(0, 0, 0.06 * math.sin(TAU * t - 1))}
        p.update(folded(1.0))
        return p

    def gait(amp, knee, bob, wing_k):
        def fn(t):
            sn, cs = math.sin(TAU * t), math.cos(TAU * t)
            p = {'thigh_l': R(amp * sn), 'thigh_r': R(-amp * sn),
                 'shin_l': R(-knee * max(0.0, cs)), 'shin_r': R(-knee * max(0.0, -cs)),
                 'foot_l': R(0.3 * max(0.0, -sn)), 'foot_r': R(0.3 * max(0.0, sn)),
                 'neck': R(0.12 * math.sin(2 * TAU * t)), 'head': R(-0.12 * math.sin(2 * TAU * t)),
                 'pelvis': RL((0, 0, 0.08 * sn), (0, 0, -bob * (0.5 + 0.5 * math.cos(2 * TAU * t)))),
                 'tail_01': R(0.05 * math.cos(2 * TAU * t))}
            p.update(folded(wing_k))
            return p
        return fn

    def fly(t):
        a = TAU * t
        p = {'root': RL((-0.35, 0, 0), (0, 0, 1.4 + 0.1 * math.sin(a - 1.0))), 'neck': R(-0.2), 'head': R(0.4),
             'tail_01': R(0.25), 'tail_02': R(0.1 + 0.05 * math.sin(a))}
        p.update(wings(0.1 + 0.8 * math.sin(a), 0.4 * math.sin(a - 0.5), 0.3 * math.sin(a - 1.0)))
        for side in ('l', 'r'):
            p[f'thigh_{side}'] = R(-1.1)
            p[f'shin_{side}'] = R(1.3)
            p[f'foot_{side}'] = R(-0.6)
        return p

    def wingflap(t):
        a = TAU * t
        p = {'chest': R(0.1 * math.sin(a)), 'neck': R(-0.1), 'head': R(0.1)}
        p.update(wings(0.2 + 0.6 * math.sin(a), 0.3 * math.sin(a - 0.5), 0.2 * math.sin(a - 1.0)))
        return p

    def attack(t):
        wind = ease(t / 0.35) * (1 - ease((t - 0.35) / 0.2))
        strike = ease((t - 0.35) / 0.15) * (1 - ease((t - 0.7) / 0.3))
        p = {'chest': R(0.3 * wind - 0.2 * strike), 'neck': R(0.4 * wind - 0.7 * strike), 'head': R(0.2 * strike),
             'beak': R(-0.3 * strike)}
        p.update(wings(0.9 * wind + 0.3 * strike, -0.2 * wind, 0.2 * wind))
        return p

    def hit(t):
        k = math.sin(math.pi * min(1.0, t / 0.35)) * (1 - ease((t - 0.35) / 0.65))
        p = {'chest': R(0.25 * k), 'neck': R(0.3 * k), 'head': R(0.2 * k, 0, 0.25 * k), 'pelvis': RL(loc=(0, -0.06 * k, 0))}
        f = folded(1.0 - 0.5 * k)
        p.update(f)
        return p

    def death(t):
        k = ease(t / 0.8)
        p = {'root': RL((0, -1.2 * k, 0), (0.25 * k, 0, -0.35 * k)), 'neck': R(-0.6 * k), 'head': R(-0.3 * k), 'beak': R(-0.2 * k)}
        for side in ('l', 'r'):
            p[f'thigh_{side}'] = R(0.6 * k)
            p[f'shin_{side}'] = R(-0.8 * k)
        p.update(folded(1.0 - 0.7 * k))
        return p

    an.clip('Idle', 90, idle, step=3)
    an.clip('Walk', 30, gait(0.5, 0.8, 0.03, 1.0), step=2)
    an.clip('Run', 18, gait(0.85, 1.3, 0.06, 0.85), step=1)
    an.clip('Fly', 24, fly, step=1)
    an.clip('WingFlap', 24, wingflap, step=1)
    an.clip('Attack_A', 30, attack, step=1)
    an.clip('Hit', 15, hit, step=1)
    an.clip('Death', 45, death, step=1)


# --------------------------------------------------------------------------- props
# Static props have no rig (category "prop", rig omitted in models.json); animated props use nexo-prop-v1
# (root + 1-3 part bones). Palettes come from the model's "colors" list in models.json.
def add_mesh_socket(ob, name, pos):
    """Empty node 'socket_*' parented to a mesh node (rigless props have no bones)."""
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = 'ARROWS'
    e.empty_display_size = 0.1
    bpy.context.scene.collection.objects.link(e)
    e.parent = ob
    e.location = Vector(pos)
    return e


def prop_crate(model, c):
    wood = make_material('wood', c[0], rough=0.8)
    frame = make_material('frame', c[1], rough=0.75)
    metal = make_material('metal', c[2], rough=0.4, metal=0.7)
    body = Part('body')
    S, h = 0.8, 0.4                                       # 0.8 m cube standing on the ground
    body.box((0, 0, h), (S - 0.04, S - 0.04, S - 0.04), wood, 'root')
    e, t = S / 2 - 0.035, 0.07
    for x in (-e, e):                                     # 12 frame beams
        for y in (-e, e):
            body.box((x, y, h), (t, t, S), frame, 'root')
    for x in (-e, e):
        for z in (h - e, h + e):
            body.box((x, 0, z), (t, S - 2 * t, t), frame, 'root')
    for y in (-e, e):
        for z in (h - e, h + e):
            body.box((0, y, z), (S - 2 * t, t, t), frame, 'root')
    d = math.atan2(S - 2 * t, S - 2 * t)
    L = math.hypot(S - 2 * t, S - 2 * t)
    for y in (-S / 2, S / 2):                             # diagonal braces front/back
        body.box((0, y, h), (L, 0.03, 0.08), frame, 'root', rot=(0, d, 0))
    for x in (-S / 2, S / 2):                             # diagonal braces left/right
        body.box((x, 0, h), (0.03, L, 0.08), frame, 'root', rot=(-d, 0, 0))
    for x in (-1, 1):                                     # metal corner caps
        for y in (-1, 1):
            for z in (h - S / 2 + 0.05, h + S / 2 - 0.05):
                body.box((x * (S / 2 - 0.03), y * (S / 2 - 0.03), z), (0.1, 0.1, 0.1), metal, 'root')
    return [body.finish(None)]


def prop_barrel(model, c):
    wood = make_material('staves', c[0], rough=0.75)
    hoop = make_material('hoops', c[1], rough=0.35, metal=0.8)
    lid = make_material('lid', c[2], rough=0.8)
    body = Part('body')
    rows = [(0.0, 0.3), (0.2, 0.355), (0.45, 0.38), (0.7, 0.355), (0.9, 0.3)]
    for (z0, r0), (z1, r1) in zip(rows, rows[1:]):
        body.limb((0, 0, z0), (0, 0, z1), r0, r1, wood, 'root', seg=16)
    body.limb((0, 0, 0.88), (0, 0, 0.905), 0.285, 0.285, lid, 'root', seg=16)
    body.box((0, 0, 0.91), (0.42, 0.06, 0.02), hoop, 'root')        # lid brace
    for z, r in ((0.08, 0.322), (0.3, 0.37), (0.6, 0.37), (0.82, 0.322)):
        body.torus((0, 0, z), r, 0.014, hoop, 'root', maj=24, mino=4)
    body.box((0, 0.375, 0.42), (0.05, 0.03, 0.05), hoop, 'root')       # bung
    return [body.finish(None)]


def prop_signpost(model, c):
    wood = make_material('post', c[0], rough=0.8)
    board = make_material('boards', c[1], rough=0.7)
    stone = make_material('stone', c[2], rough=0.9)
    paint = make_material('paint', c[3], rough=0.5)
    body = Part('body')
    body.box((0, 0, 1.0), (0.12, 0.12, 2.0), wood, 'root')
    body.limb((0, 0, 2.0), (0, 0, 2.12), 0.085, 0.0, wood, 'root', seg=4)
    for z, yaw, ln, sx in ((1.75, 0.0, 0.75, 1), (1.45, 0.35, 0.65, -1), (1.18, -0.25, 0.55, 1)):
        d = Vector((math.cos(yaw) * sx, math.sin(yaw) * sx, 0))         # board direction away from the post
        n = Vector((-math.sin(yaw), math.cos(yaw), 0))                   # board front normal
        mid = d * (0.06 + ln / 2) + Vector((0, 0, z))
        body.box(tuple(mid), (ln, 0.04, 0.2), board, 'root', rot=(0, 0, yaw))
        end = d * (0.06 + ln) + Vector((0, 0, z))
        body.box(tuple(end), (0.1414, 0.036, 0.1414), board, 'root', rot=(0, math.pi / 4, yaw))   # arrow tip (thinner: no merge with board)
        for side in (1, -1):                                             # painted stripe on both faces
            body.box(tuple(mid + n * 0.022 * side), (ln * 0.7, 0.01, 0.04), paint, 'root', rot=(0, 0, yaw))
    for k in range(6):                                    # stones around the foot
        a = TAU * k / 6 + 0.3
        body.sphere((0.2 * math.cos(a), 0.2 * math.sin(a), 0.05), (0.12, 0.1, 0.08), stone, 'root', seg=6, rings=4, rot=(0, 0, a))
    return [body.finish(None)]


def prop_lantern(model, c):
    metal = make_material('iron', c[0], rough=0.45, metal=0.8)
    glass = make_material('glow_glass', c[1], rough=0.2, emissive=c[2], strength=2.0)   # lit panes
    trim = make_material('brass', c[3], rough=0.35, metal=0.9)
    body = Part('body')
    body.box((0, 0, 0.025), (0.26, 0.26, 0.05), metal, 'root')            # foot plate
    body.box((0, 0, 0.065), (0.2, 0.2, 0.03), trim, 'root')
    for x in (-0.09, 0.09):                                               # corner posts
        for y in (-0.09, 0.09):
            body.box((x, y, 0.22), (0.025, 0.025, 0.3), metal, 'root')
    body.box((0, 0, 0.22), (0.17, 0.17, 0.28), glass, 'root')            # glowing glass block
    for x in (-0.085, 0.085):                                             # mid crossbars
        body.box((x, 0, 0.22), (0.012, 0.18, 0.012), metal, 'root')
    body.box((0, 0, 0.385), (0.24, 0.24, 0.03), metal, 'root')
    body.limb((0, 0, 0.4), (0, 0, 0.52), 0.17, 0.03, metal, 'root', seg=4)   # roof
    for x in (-0.04, 0.04):                                               # carry handle
        body.box((x, 0, 0.555), (0.014, 0.014, 0.09), trim, 'root')
    body.box((0, 0, 0.6), (0.094, 0.014, 0.014), trim, 'root')
    ob = body.finish(None)
    add_mesh_socket(ob, 'socket_light', (0, 0, 0.2))
    return [ob]


STATIC_PROPS = {'prop-crate': prop_crate, 'prop-barrel': prop_barrel, 'prop-signpost': prop_signpost, 'prop-lantern': prop_lantern}


def build_prop(model, cfg):
    c = model['colors']
    if not model.get('rig'):
        objs = STATIC_PROPS[model['id']](model, c)
        for o in objs:
            o['category'] = 'prop'
            o['facing'] = '-Z'
        return None
    return ANIMATED_PROPS[model['id']](model, c)


def prop_chest(model, c):
    """Treasure chest: lid on part_01 hinged at the back edge, clip Open, socket_loot inside."""
    wood = make_material('wood', c[0], rough=0.75)
    band = make_material('bands', c[1], rough=0.35, metal=0.85)
    lining = make_material('lining', c[2], rough=0.9)
    gold = make_material('gold', c[3], rough=0.3, metal=0.9, emissive=c[3], strength=0.3)
    W, D, H = 0.9, 0.56, 0.42                             # base width (X), depth (Y, +Y = front), height
    hy, hz = -D / 2, H                                    # hinge line at the back top edge
    arm = build_armature(model['id'], [
        ('root', (0, 0, 0), (0, 0.3, 0), None),
        ('part_01', (0, hy, hz), (0, hy + D, hz), 'root'),   # lid, pivots about X at the hinge
    ], 1.0)
    body = Part('body')
    body.box((0, 0, H / 2), (W, D, H), wood, 'root')
    body.box((0, 0, H - 0.005), (W - 0.08, D - 0.08, 0.012), lining, 'root')     # inner floor seen when open
    for x in (-W / 2 + 0.12, W / 2 - 0.12):               # metal bands around the base
        body.box((x, 0, H / 2), (0.06, D + 0.02, H + 0.01), band, 'root')
    body.box((0, D / 2 + 0.01, H - 0.08), (0.12, 0.03, 0.14), band, 'root')      # lock plate
    body.box((0, D / 2 + 0.03, H - 0.1), (0.04, 0.02, 0.05), gold, 'root')       # keyhole stud
    for x, y, sx in ((-0.18, -0.04, 0.17), (0.06, 0.05, 0.2), (0.24, -0.06, 0.12)):   # coin heaps inside
        body.sphere((x, y, H - 0.01), (sx, sx * 0.7, 0.06), gold, 'root', seg=8, rings=4)

    def lid_arc(x0, x1, r, zc, mat, seg=8):
        """Closed half-barrel along X: semicircle profile (y, z) above the rim, squashed in z."""
        prof = [(r * math.cos(math.pi * i / seg), zc + 0.6 * r * math.sin(math.pi * i / seg)) for i in range(seg + 1)]
        wt = {'part_01': 1.0}
        for (y0, z0), (y1, z1) in zip(prof, prof[1:]):
            body.poly([(x0, y0, z0), (x0, y1, z1), (x1, y1, z1), (x1, y0, z0)], [wt] * 4, mat)
        body.poly([(x1, y, z) for y, z in prof], [wt] * len(prof), mat)
        body.poly([(x0, y, z) for y, z in reversed(prof)], [wt] * len(prof), mat)
        body.poly([(x0, prof[-1][0], zc), (x1, prof[-1][0], zc), (x1, prof[0][0], zc), (x0, prof[0][0], zc)], [wt] * 4, mat)
    # lid on part_01: flat skirt + half-barrel top + metal bands and hasp
    body.box((0, 0, H + 0.04), (W, D, 0.08), wood, 'part_01')
    lid_arc(-W / 2, W / 2, D / 2, H + 0.079, wood)   # 1 mm overlap: no vertex merge with the skirt
    for x in (-W / 2 + 0.12, W / 2 - 0.12):
        body.box((x, 0, H + 0.04), (0.06, D + 0.02, 0.085), band, 'part_01')
        lid_arc(x - 0.03, x + 0.03, D / 2 + 0.012, H + 0.08, band)
    body.box((0, D / 2 + 0.01, H + 0.03), (0.1, 0.03, 0.08), band, 'part_01')    # lid hasp
    body.finish(arm)
    arm['rigFamily'] = 'nexo-prop-v1'
    arm['facing'] = '-Z'
    add_socket(arm, 'socket_loot', 'root', (0, 0, H + 0.08), 1.0)
    an = Animator(arm, 1.0)

    def open_(t):
        a = ease(t / 0.55) * 1.95 - 0.12 * math.sin(math.pi * max(0.0, min(1.0, (t - 0.55) / 0.45)))
        rattle = 0.02 * math.sin(TAU * 3 * t) * (1 - ease(t / 0.2))
        return {'part_01': R(a), 'root': RL((0, 0, rattle), (0, 0, 0.012 * math.sin(math.pi * min(1.0, t / 0.15))))}
    an.clip('Open', 30, open_, step=1)
    return arm


def prop_banner(model, c):
    """Banner on a pole; the cloth hangs from a crossbar and is skinned to a 3-bone chain (part_01..03), clip Wave."""
    pole = make_material('pole', c[0], rough=0.7)
    cloth = make_material('cloth', c[1], rough=0.85, double_sided=True)
    emblem = make_material('emblem', c[2], rough=0.4, emissive=c[2], strength=0.6, double_sided=True)
    metal = make_material('metal', c[3], rough=0.35, metal=0.85)
    top, bot = 2.28, 1.0
    zs = [top, top - (top - bot) / 3, top - 2 * (top - bot) / 3, bot]
    arm = build_armature(model['id'], [
        ('root', (0, 0, 0), (0, 0.3, 0), None),
        ('part_01', (0, 0.05, zs[0]), (0, 0.05, zs[1]), 'root'),
        ('part_02', (0, 0.05, zs[1]), (0, 0.05, zs[2]), 'part_01'),
        ('part_03', (0, 0.05, zs[2]), (0, 0.05, zs[3]), 'part_02'),
    ], 1.0)
    body = Part('body')
    body.limb((0, 0, 0), (0, 0, 2.5), 0.045, 0.035, pole, 'root', seg=8)
    body.sphere((0, 0, 2.55), (0.06, 0.06, 0.06), metal, 'root', seg=8, rings=5)
    body.limb((-0.42, 0.05, 2.32), (0.42, 0.05, 2.32), 0.022, 0.022, pole, 'root', seg=6)
    body.box((0, 0, 0.06), (0.32, 0.32, 0.12), metal, 'root')                    # weighted foot
    body.box((0, 0.05, 2.32), (0.07, 0.07, 0.07), metal, 'root')                 # crossbar clamp

    def w(z):  # blend weights across the bone chain so the cloth bends smoothly
        f = (top - z) / (top - bot) * 3
        if f <= 0.5:
            return {'part_01': 1.0}
        if f >= 2.5:
            return {'part_03': 1.0}
        i = int(f - 0.5)
        k = (f - 0.5) - i
        names = ['part_01', 'part_02', 'part_03']
        return {names[i]: 1 - k, names[i + 1]: k} if k > 1e-6 else {names[i]: 1.0}
    xs = [-0.36, -0.12, 0.12, 0.36]
    rows = [top - i * (top - bot) / 6 for i in range(7)]
    for z0, z1 in zip(rows, rows[1:]):
        for x0, x1 in zip(xs, xs[1:]):
            pts = [(x0, 0.05, z0), (x1, 0.05, z0), (x1, 0.05, z1), (x0, 0.05, z1)]
            body.poly(pts, [w(p[2]) for p in pts], cloth)
    tip = (0, 0.05, bot - 0.22)                                                   # swallow-tail point
    for x0, x1 in zip(xs, xs[1:]):
        pts = [(x0, 0.05, bot), (x1, 0.05, bot), tip]
        body.poly(pts, [w(bot), w(bot), {'part_03': 1.0}], cloth)
    for side in (1, -1):                                                          # emblem diamond on both faces
        y = 0.05 + 0.006 * side
        e = [(0, y, 1.92), (0.16, y, 1.66), (0, y, 1.4), (-0.16, y, 1.66)]
        body.poly(e if side > 0 else list(reversed(e)), [w(p[2]) for p in e] if side > 0 else [w(p[2]) for p in reversed(e)], emblem)
    body.finish(arm)
    arm['rigFamily'] = 'nexo-prop-v1'
    arm['facing'] = '-Z'
    an = Animator(arm, 1.0)

    def wave(t):
        p = {}
        for i, b in enumerate(('part_01', 'part_02', 'part_03')):
            ph = TAU * t - 0.9 * (i + 1)
            p[b] = R(0.16 * math.sin(ph) * (0.6 + 0.3 * i), 0, 0.05 * math.sin(ph + 0.7))
        return p
    an.clip('Wave', 48, wave, step=2)
    return arm


def prop_campfire(model, c):
    """Campfire: stone ring + logs on root, three flame tongues on part_01..03, clip Loop."""
    stone = make_material('stone', c[0], rough=0.9)
    wood = make_material('logs', c[1], rough=0.85)
    flame = make_material('flame', c[2], rough=0.4, emissive=c[2], strength=1.5)
    core = make_material('ember', c[3], rough=0.4, emissive=c[3], strength=2.5)
    bases = [(0.0, 0.0), (0.09, -0.06), (-0.08, 0.07)]
    arm = build_armature(model['id'], [('root', (0, 0, 0), (0, 0.3, 0), None)] + [
        (f'part_0{i + 1}', (x, y, 0.12), (x, y, 0.4 - 0.08 * i), 'root') for i, (x, y) in enumerate(bases)], 1.0)
    body = Part('body')
    for k in range(9):
        a = TAU * k / 9
        body.sphere((0.42 * math.cos(a), 0.42 * math.sin(a), 0.06), (0.1, 0.08, 0.07), stone, 'root', seg=6, rings=4, rot=(0, 0, a))
    for k in range(4):                                                            # crossed logs, tipped inwards
        a = TAU * k / 4 + 0.4
        out = (0.34 * math.cos(a), 0.34 * math.sin(a), 0.05)
        body.limb(out, (0.04 * math.cos(a), 0.04 * math.sin(a), 0.2), 0.045, 0.035, wood, 'root', seg=6)
    body.sphere((0, 0, 0.06), (0.2, 0.2, 0.05), core, 'root', seg=10, rings=4)
    for i, (x, y) in enumerate(bases):
        hgt = 0.48 - 0.1 * i
        body.limb((x, y, 0.1), (x, y, 0.1 + hgt), 0.11 - 0.015 * i, 0.0, flame, f'part_0{i + 1}', seg=6)
        body.limb((x, y, 0.1), (x, y, 0.1 + hgt * 0.6), 0.06, 0.0, core, f'part_0{i + 1}', seg=6)
    body.finish(arm)
    arm['rigFamily'] = 'nexo-prop-v1'
    arm['facing'] = '-Z'
    an = Animator(arm, 1.0)

    def loop(t):
        p = {}
        for i in range(3):
            ph = TAU * (2 * t) + 2.1 * i
            p[f'part_0{i + 1}'] = RL((0.12 * math.sin(ph), 0.1 * math.cos(ph * 0.5 + i), 0.3 * math.sin(TAU * t + i)),
                                     (0, 0, 0.015 * math.sin(2 * ph)))
        return p
    an.clip('Loop', 30, loop, step=1)
    return arm


ANIMATED_PROPS = {'prop-chest': prop_chest, 'prop-banner': prop_banner, 'prop-campfire': prop_campfire}


# --------------------------------------------------------------------------- export
def export(path):
    bpy.ops.export_scene.gltf(
        filepath=path, export_format='GLB', use_selection=False, export_yup=True,
        export_apply=False, export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT',
        export_skins=True, export_all_influences=False, export_def_bones=False,
        export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
        export_frame_step=1, export_anim_slide_to_zero=True, export_reset_pose_bones=True,
        export_extras=True, export_cameras=False, export_lights=False)


def main():
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument('--repo', default='.')
    ap.add_argument('--out', default='assets/models')
    ap.add_argument('--only', default='')
    ap.add_argument('--save-blend', default='', help='directory for editable .blend sources (optional)')
    a = ap.parse_args(argv)
    repo = os.path.abspath(a.repo)
    cfg = json.load(open(os.path.join(repo, 'tools/blender/models.json')))
    creatures = {c['id']: c for c in json.load(open(os.path.join(repo, 'data/dragons.json')))['creatures']}
    out = os.path.join(repo, a.out)
    os.makedirs(out, exist_ok=True)
    only = set(filter(None, a.only.split(',')))
    by_id = {m['id']: m for m in cfg['models']}
    global BLOCKY
    for model in cfg['models']:
        mid = model['id']
        if only and mid not in only:
            continue
        reset_scene(mid, cfg.get('fps', 30))
        MAT_HEX.clear()
        BLOCKY = None
        if model.get('variantOf'):  # variant: original's parameters, variant's id/style; built from the original's data
            src = by_id[model['variantOf']]
            model = {**src, **model, 'id': mid}
            mid_src = src['id']
            if model.get('style') == 'blocky':
                BLOCKY = BLOCKY_FAMILIES[model['rig']]
        else:
            mid_src = mid
        if model.get('builder') == 'infernal':
            import infernal_assets
            infernal_assets.build(model)
        elif model.get('builder') == 'batch2':  # fauna / enemies / items, see nexo_batch2.py
            sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
            import nexo_batch2
            nexo_batch2.build(model, cfg, repo)
        elif not model.get('rig') or model['rig'] == 'nexo-prop-v1':
            build_prop(model, cfg)
        elif model['rig'] == 'nexo-humanoid-v1':
            build_humanoid(model, cfg, repo)
        elif model['rig'] in ('nexo-dragon-v1', 'nexo-quadruped-v1'):
            build_dragon(model, cfg, creatures.get(mid_src) or {'colors': model['colors'], 'element': model.get('element', 'neutral')})
        elif model['rig'] == 'nexo-phoenix-v1':
            build_phoenix(model, cfg, creatures[mid_src])
        else:
            raise SystemExit('unknown rig ' + model['rig'])
        if model['category'] == 'item':
            from physical_assets import item_details
            item_details(model, Part, list(bpy.data.materials))
        if mid in ('enemy-shardling','enemy-bogwraith'):
            from physical_assets import guardian_details
            guardian_details(model, Part)
        if model['category']=='fauna':
            from lifelike_details import fauna_details
            fauna_details(model,Part)
        if model['category'] in ('avatar','creature','mount','fauna'):
            from species_overdrive import apply as species_overdrive
            species_overdrive(model,builder=sys.modules[__name__])
        path = os.path.join(out, mid + '.glb')
        export(path)
        if a.save_blend:
            os.makedirs(a.save_blend, exist_ok=True)
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.abspath(a.save_blend), mid + '.blend'))
        print(f'[nexo] exported {path} ({os.path.getsize(path)} bytes)')


if __name__ == '__main__':
    main()

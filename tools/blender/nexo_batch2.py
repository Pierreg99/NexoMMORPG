"""Batch 2 builders: fauna, hostile creatures, armor, consumables, relics.

Called from build_models.py for models with "builder": "batch2" in tools/blender/models.json.
Reuses the Part / Animator / socket helpers from build_models.py.
Coordinates are Blender space (Z up, character faces +Y = glTF -Z), meters.

Rigs introduced here (documented in docs/ASSET_PIPELINE.md):
  nexo-critter-v1  small quadruped (fox, frog)       15 bones
  nexo-bird-v1     small bird                        11 bones
  nexo-insect-v1   six-legged insect (beetle)        14 bones
  nexo-brute-v1    hostile biped, bone-compatible with nexo-humanoid-v1 (20 bones)
  nexo-relic-v1    root + spin, for floating relic items with a looping Spin clip
Armor and consumables are rigless static meshes with a socket_attach node and slot hints in node extras.
"""
import math

import build_models as bm
from build_models import Part, R, RL, TAU, ease, make_material, build_armature, Animator, add_socket, add_mesh_socket, HUMANOID_BONES
from mathutils import Vector


def rtorus(p, loc, R, r, mat, bone, rot=(0, 0, 0), maj=24, mino=5):
    """Torus at loc rotated by Euler rot (Part.torus only builds in the XY plane)."""
    from mathutils import Euler
    M = Euler(rot).to_matrix()
    c0 = Vector(loc) * p.s
    rows = []
    for i in range(maj):
        a = TAU * i / maj
        row = []
        for j in range(mino):
            b = TAU * j / mino
            q = Vector(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), r * math.sin(b))) * p.s
            row.append(p.bm.verts.new(c0 + M @ q))
        rows.append(row)
    for i in range(maj):
        for j in range(mino):
            p.bm.faces.new((rows[i][j], rows[(i + 1) % maj][j], rows[(i + 1) % maj][(j + 1) % mino], rows[i][(j + 1) % mino]))
    p._tag([v for row in rows for v in row], mat, bone)


def _rgb(c, i, default='#888888'):
    return c[i] if len(c) > i else default


# =========================================================================== fauna: critter rig
def critter_bones(L, H, tail=True):
    """L = body half-length, H = shoulder height."""
    b = [
        ('root', (0, 0, 0), (0, 0.3 * L, 0), None),
        ('pelvis', (0, -0.6 * L, H), (0, -0.1 * L, H), 'root'),
        ('spine', (0, -0.1 * L, H), (0, 0.35 * L, H * 1.02), 'pelvis'),
        ('chest', (0, 0.35 * L, H * 1.02), (0, 0.75 * L, H * 1.06), 'spine'),
        ('head', (0, 0.8 * L, H * 1.15), (0, 1.25 * L, H * 1.15), 'chest'),
        ('tail_01', (0, -0.6 * L, H), (0, -1.1 * L, H * 1.05), 'pelvis'),
        ('tail_02', (0, -1.1 * L, H * 1.05), (0, -1.6 * L, H * 1.1), 'tail_01'),
    ]
    for side, sx in (('l', -1), ('r', 1)):
        w = 0.32 * L
        b += [
            (f'upperarm_{side}', (w * sx, 0.6 * L, H * 0.9), (w * sx, 0.62 * L, H * 0.45), 'chest'),
            (f'forearm_{side}', (w * sx, 0.62 * L, H * 0.45), (w * sx, 0.6 * L, 0.0), f'upperarm_{side}'),
            (f'thigh_{side}', (w * sx, -0.5 * L, H * 0.9), (w * sx, -0.35 * L, H * 0.45), 'pelvis'),
            (f'shin_{side}', (w * sx, -0.35 * L, H * 0.45), (w * sx, -0.55 * L, 0.0), f'thigh_{side}'),
        ]
    return b


def build_fox(model):
    c = model['colors']
    fur = make_material('fur', c[0], rough=0.8)
    cream = make_material('cream', c[1], rough=0.8)
    dark = make_material('dark', c[2], rough=0.6)
    eye = make_material('eye', _rgb(c, 3, '#ffd27a'), rough=0.12)
    L, H = 0.32, 0.3
    arm = build_armature(model['id'], critter_bones(L, H), 1.0)
    p = Part('body')
    def loft(sections,material):
        # One continuous anatomical surface, with blended weights across existing joints.
        rings=[]
        for y,z,rx,rz,weights in sections:
            rings.append([(rx*math.cos(i*TAU/24),y,z+rz*math.sin(i*TAU/24)) for i in range(24)])
        for row in range(len(rings)-1):
            for i in range(24):
                j=(i+1)%24
                p.poly([rings[row][i],rings[row][j],rings[row+1][j],rings[row+1][i]],
                    [sections[row][4]]*2+[sections[row+1][4]]*2,material,smooth=True)
        p.poly(list(reversed(rings[0])),[sections[0][4]]*24,material,smooth=True)
        p.poly(rings[-1],[sections[-1][4]]*24,material,smooth=True)
    loft([(-.26,.3,.045,.055,{'pelvis':1}),(-.18,.3,.092,.095,{'pelvis':.8,'spine':.2}),
          (-.06,.315,.108,.092,{'pelvis':.25,'spine':.75}),(.07,.315,.111,.099,{'spine':.75,'chest':.25}),
          (.17,.315,.095,.105,{'spine':.2,'chest':.8}),(.235,.33,.058,.075,{'chest':1})],fur)
    p.sphere((0, 0.6 * L, H * 0.98), (0.09, 0.1, 0.09), cream, 'chest', seg=10, rings=6)
    p.sphere((0, 0.92 * L, H * 1.17), (0.08, 0.085, 0.075), fur, 'head', seg=12, rings=7)
    p.sphere((0,.366,.33),(.035,.075,.024),cream,'head',seg=18,rings=10)
    p.sphere((0, 1.38 * L, H * 1.08), (0.014, 0.014, 0.014), dark, 'head', seg=6, rings=4)
    for sx in (-1, 1):
        p.limb((0.045 * sx, 0.9 * L, H * 1.3), (0.065 * sx, 0.86 * L, H * 1.6), 0.03, 0.0, fur, 'head', seg=4, flat=(1.0, 0.45))
        p.limb((0.045 * sx, 0.905 * L, H * 1.32), (0.06 * sx, 0.875 * L, H * 1.52), 0.017, 0.0, dark, 'head', seg=4, flat=(1.0, 0.4))
        p.sphere((0.035 * sx, 1.13 * L, H * 1.22), (0.012, 0.01, 0.012), eye, 'head', seg=6, rings=4)
    loft([(-.19,.30,.035,.035,{'tail_01':1}),(-.27,.31,.055,.05,{'tail_01':1}),
          (-.35,.325,.071,.062,{'tail_01':.5,'tail_02':.5}),(-.43,.333,.064,.056,{'tail_02':1}),
          (-.50,.335,.035,.033,{'tail_02':1}),(-.54,.337,.008,.009,{'tail_02':1})],fur)
    p.sphere((0,-.505,.337),(.034,.053,.03),cream,'tail_02',seg=12,rings=7)
    w = 0.32 * L
    for side, sx in (('l', -1), ('r', 1)):
        p.sphere((w*sx,.58*L,H*.87),(.045,.052,.065),fur,'upperarm_'+side,seg=14,rings=8)
        p.sphere((w*sx,.62*L,H*.45),(.025,.025,.028),fur,'forearm_'+side,seg=12,rings=7)
        p.sphere((w*sx*.85,-.48*L,H*.82),(.056,.067,.076),fur,'thigh_'+side,seg=14,rings=8)
        p.sphere((w*sx,-.35*L,H*.45),(.027,.03,.03),fur,'shin_'+side,seg=12,rings=7)
        p.limb((w * sx, 0.6 * L, H * 0.95), (w * sx, 0.62 * L, H * 0.45), 0.03, 0.022, fur, f'upperarm_{side}', seg=6)
        p.limb((w * sx, 0.62 * L, H * 0.45), (w * sx, 0.6 * L, 0.02), 0.02, 0.016, dark, f'forearm_{side}', seg=6)
        p.sphere((w * sx, 0.63 * L, 0.015), (0.02, 0.03, 0.015), dark, f'forearm_{side}', seg=6, rings=4)
        p.limb((w * sx, -0.5 * L, H * 0.95), (w * sx, -0.35 * L, H * 0.45), 0.045, 0.025, fur, f'thigh_{side}', seg=6)
        p.limb((w * sx, -0.35 * L, H * 0.45), (w * sx, -0.55 * L, 0.02), 0.02, 0.016, dark, f'shin_{side}', seg=6)
        p.sphere((w * sx, -0.52 * L, 0.015), (0.02, 0.03, 0.015), dark, f'shin_{side}', seg=6, rings=4)
    p.finish(arm)
    add_socket(arm, 'socket_head', 'head', (0, 0.95 * L, H * 1.42), 1.0)
    an = Animator(arm, 1.0)
    an.clip('Idle', 90, critter_idle, step=3)
    an.clip('Walk', 24, critter_walk(0.45, 0.6, 0.012), step=1)
    return arm


def critter_idle(t):
    b = math.sin(TAU * t)
    return {'chest': R(0.03 * b), 'head': R(0.05 * math.sin(TAU * t + 1), 0, 0.25 * math.sin(TAU * t)),
            'tail_01': R(0, 0, 0.3 * math.sin(2 * TAU * t)), 'tail_02': R(0, 0, 0.4 * math.sin(2 * TAU * t - 0.8))}


def critter_walk(amp, knee, bob):
    def fn(t):
        ph = {'l_f': 0.0, 'r_h': 0.0, 'r_f': 0.5, 'l_h': 0.5}
        p = {}
        for side in ('l', 'r'):
            a = TAU * (t + ph[f'{side}_f'])
            p[f'upperarm_{side}'] = R(amp * math.sin(a))
            p[f'forearm_{side}'] = R(-knee * max(0.0, math.cos(a)))
            a = TAU * (t + ph[f'{side}_h'])
            p[f'thigh_{side}'] = R(amp * math.sin(a))
            p[f'shin_{side}'] = R(knee * max(0.0, math.cos(a)))
        p['pelvis'] = RL((0, 0, 0.04 * math.sin(TAU * t)), (0, 0, -bob * (0.5 + 0.5 * math.cos(2 * TAU * t))))
        p['head'] = R(-0.05 * math.sin(2 * TAU * t))
        p['tail_01'] = R(0.1, 0, 0.15 * math.sin(TAU * t))
        p['tail_02'] = R(0, 0, 0.2 * math.sin(TAU * t - 0.7))
        return p
    return fn


def build_frog(model):
    c = model['colors']
    skin = make_material('skin', c[0], rough=0.35)
    belly = make_material('belly', c[1], rough=0.5)
    spots = make_material('spots', c[2], rough=0.4)
    eye = make_material('eye', _rgb(c, 3, '#f5e663'), rough=0.12)
    L, H = 0.07, 0.06
    arm = build_armature(model['id'], critter_bones(L, H), 1.0)
    p = Part('body')
    p.sphere((0, -0.1 * L, H * 1.05), (0.055, 0.075, 0.042), skin, 'spine', seg=14, rings=8, rot=(0.35, 0, 0))
    p.sphere((0, 0.05 * L, H * 0.85), (0.045, 0.06, 0.025), belly, 'spine', seg=12, rings=6)
    p.sphere((0, 0.9 * L, H * 1.25), (0.045, 0.035, 0.025), skin, 'head', seg=12, rings=6)
    for sx in (-1, 1):
        p.sphere((0.028 * sx, 0.95 * L, H * 1.6), (0.016, 0.016, 0.016), eye, 'head', seg=8, rings=5)
        p.sphere((0.028 * sx, 1.08 * L, H * 1.62), (0.007, 0.004, 0.009), spots, 'head', seg=6, rings=4)
        for k, (dy, dz) in enumerate(((-0.4, 1.35), (0.2, 1.45), (-0.9, 1.15))):
            p.sphere((0.022 * sx * (1 - 0.3 * k), dy * L, H * dz), (0.009, 0.009, 0.004), spots, 'spine', seg=6, rings=3)
    w = 0.32 * L
    for side, sx in (('l', -1), ('r', 1)):
        p.limb((w * sx * 1.6, 0.6 * L, H * 0.9), (w * sx * 2.2, 0.62 * L, H * 0.45), 0.009, 0.007, skin, f'upperarm_{side}', seg=6)
        p.limb((w * sx * 2.2, 0.62 * L, H * 0.45), (w * sx * 2.2, 0.75 * L, 0.004), 0.007, 0.005, skin, f'forearm_{side}', seg=6)
        p.sphere((w * sx * 2.2, 0.85 * L, 0.004), (0.012, 0.012, 0.003), belly, f'forearm_{side}', seg=6, rings=3)
        p.limb((w * sx * 1.8, -0.5 * L, H * 0.9), (w * sx * 3.2, -0.1 * L, H * 0.45), 0.016, 0.01, skin, f'thigh_{side}', seg=6)
        p.limb((w * sx * 3.2, -0.1 * L, H * 0.45), (w * sx * 2.6, -0.9 * L, 0.005), 0.01, 0.006, skin, f'shin_{side}', seg=6)
        p.sphere((w * sx * 2.8, -0.7 * L, 0.004), (0.018, 0.022, 0.003), belly, f'shin_{side}', seg=6, rings=3)
    p.finish(arm)
    add_socket(arm, 'socket_head', 'head', (0, 0.9 * L, H * 1.7), 1.0)
    an = Animator(arm, 1.0)

    def idle(t):
        b = math.sin(2 * TAU * t)
        return {'spine': RL(loc=(0, 0, 0.0015 * b)), 'head': R(0.04 * math.sin(TAU * t), 0, 0.1 * math.sin(TAU * t + 0.5))}

    def hop(t):
        crouch = ease(t / 0.2) * (1 - ease((t - 0.2) / 0.08)) + ease((t - 0.75) / 0.1) * (1 - ease((t - 0.85) / 0.15))
        air = math.sin(math.pi * min(1.0, max(0.0, (t - 0.25) / 0.5)))
        p = {'root': RL((-0.25 * air, 0, 0), (0, 0, 0.08 * air - 0.01 * crouch)), 'head': R(0.15 * air)}
        for side in ('l', 'r'):
            p[f'thigh_{side}'] = R(-0.3 * crouch + 0.9 * air)
            p[f'shin_{side}'] = R(0.5 * crouch - 1.1 * air)
            p[f'upperarm_{side}'] = R(-0.6 * air)
            p[f'forearm_{side}'] = R(0.4 * air)
        return p
    an.clip('Idle', 60, idle, step=2)
    an.clip('Hop', 24, hop, step=1)
    return arm


# =========================================================================== fauna: bird rig
BIRD_BONES = [
    ('root', (0, 0, 0), (0, 0.05, 0), None),
    ('body', (0, -0.03, 0.09), (0, 0.04, 0.12), 'root'),
    ('neck', (0, 0.04, 0.12), (0, 0.06, 0.16), 'body'),
    ('head', (0, 0.06, 0.16), (0, 0.11, 0.17), 'neck'),
    ('tail', (0, -0.03, 0.09), (0, -0.11, 0.08), 'body'),
    ('wing_l', (-0.035, 0.03, 0.12), (-0.11, 0.02, 0.125), 'body'),
    ('wingtip_l', (-0.11, 0.02, 0.125), (-0.19, 0.0, 0.12), 'wing_l'),
    ('wing_r', (0.035, 0.03, 0.12), (0.11, 0.02, 0.125), 'body'),
    ('wingtip_r', (0.11, 0.02, 0.125), (0.19, 0.0, 0.12), 'wing_r'),
    ('leg_l', (-0.015, 0.0, 0.07), (-0.015, 0.01, 0.0), 'body'),
    ('leg_r', (0.015, 0.0, 0.07), (0.015, 0.01, 0.0), 'body'),
]


def build_bird(model):
    c = model['colors']
    plum = make_material('plumage', c[0], rough=0.7)
    breast = make_material('breast', c[1], rough=0.7, double_sided=True)
    beak = make_material('beak', c[2], rough=0.4)
    eye = make_material('eye', '#151515', rough=0.2)
    arm = build_armature(model['id'], BIRD_BONES, 1.0)
    p = Part('body')
    p.sphere((0, 0.0, 0.105), (0.04, 0.06, 0.04), plum, 'body', seg=12, rings=8, rot=(0.25, 0, 0))
    p.sphere((0, 0.03, 0.095), (0.032, 0.035, 0.03), breast, 'body', seg=10, rings=6)
    p.sphere((0, 0.075, 0.165), (0.026, 0.028, 0.026), plum, 'head', seg=10, rings=7)
    p.limb((0, 0.095, 0.163), (0, 0.13, 0.158), 0.009, 0.0, beak, 'head', seg=6)
    for sx in (-1, 1):
        p.sphere((0.02 * sx, 0.087, 0.172), (0.005, 0.005, 0.005), eye, 'head', seg=6, rings=4)
        s = 'l' if sx < 0 else 'r'
        p.limb((0.015 * sx, 0.0, 0.075), (0.015 * sx, 0.01, 0.005), 0.003, 0.003, beak, f'leg_{s}', seg=4)
        for k in (-1, 0, 1):
            p.limb((0.015 * sx, 0.01, 0.004), (0.015 * sx + 0.008 * k, 0.03, 0.002), 0.002, 0.001, beak, f'leg_{s}', seg=4)
    for k in range(4):  # tail feathers
        a = (k - 1.5) * 0.15
        p.limb((0, -0.04, 0.09), (math.sin(a) * 0.08, -0.04 - math.cos(a) * 0.08, 0.075), 0.012, 0.004, plum, 'tail', seg=4, flat=(1.0, 0.2))
    w = Part('wings')
    for sx, s in ((-1, 'l'), (1, 'r')):
        root, mid, tip = (0.035 * sx, 0.03, 0.12), (0.11 * sx, 0.02, 0.125), (0.19 * sx, 0.0, 0.12)
        w.poly([root, mid, (0.1 * sx, -0.04, 0.12), (0.035 * sx, -0.03, 0.115)], [{f'wing_{s}': 1}] * 4, breast)
        w.poly([mid, tip, (0.17 * sx, -0.04, 0.118), (0.1 * sx, -0.04, 0.12)],
               [{f'wing_{s}': 1}, {f'wingtip_{s}': 1}, {f'wingtip_{s}': 1}, {f'wing_{s}': 1}], plum)
        w.limb(root, mid, 0.008, 0.006, plum, f'wing_{s}', seg=5)
        w.limb(mid, tip, 0.006, 0.0, plum, f'wingtip_{s}', seg=5)
    p.finish(arm)
    w.finish(arm)
    add_socket(arm, 'socket_head', 'head', (0, 0.075, 0.195), 1.0)
    an = Animator(arm, 1.0)

    def folded():
        return {'wing_l': R(0, -0.3, 1.25), 'wingtip_l': R(0, 0, 1.6), 'wing_r': R(0, 0.3, -1.25), 'wingtip_r': R(0, 0, -1.6)}

    def idle(t):
        peck = max(0.0, math.sin(TAU * 2 * t)) ** 4
        p = {'neck': R(-0.5 * peck), 'head': R(-0.3 * peck, 0, 0.3 * math.sin(TAU * t)), 'tail': R(0.1 * math.sin(TAU * 3 * t))}
        p.update(folded())
        return p

    def fly(t):
        a = TAU * t
        p = {'root': RL((-0.15, 0, 0), (0, 0, 0.35 + 0.02 * math.sin(a - 1))),
             'wing_l': R(0, 0.1 + 0.9 * math.sin(a), 0), 'wingtip_l': R(0, 0.5 * math.sin(a - 0.6), 0),
             'wing_r': R(0, -0.1 - 0.9 * math.sin(a), 0), 'wingtip_r': R(0, -0.5 * math.sin(a - 0.6), 0),
             'leg_l': R(-1.2), 'leg_r': R(-1.2), 'tail': R(0.1 * math.sin(a)), 'head': R(0.1)}
        return p
    an.clip('Idle', 60, idle, step=2)
    an.clip('Fly', 12, fly, step=1)
    return arm


# =========================================================================== fauna: insect rig
def insect_bones():
    b = [
        ('root', (0, 0, 0), (0, 0.05, 0), None),
        ('thorax', (0, -0.01, 0.05), (0, 0.04, 0.055), 'root'),
        ('abdomen', (0, -0.01, 0.05), (0, -0.1, 0.045), 'thorax'),
        ('head', (0, 0.04, 0.055), (0, 0.075, 0.05), 'thorax'),
        ('mandible_l', (-0.012, 0.075, 0.045), (-0.008, 0.1, 0.04), 'head'),
        ('mandible_r', (0.012, 0.075, 0.045), (0.008, 0.1, 0.04), 'head'),
        ('elytra_l', (-0.005, 0.0, 0.08), (-0.015, -0.1, 0.07), 'thorax'),
        ('elytra_r', (0.005, 0.0, 0.08), (0.015, -0.1, 0.07), 'thorax'),
    ]
    for pos, y in (('f', 0.03), ('m', 0.0), ('h', -0.03)):
        for side, sx in (('l', -1), ('r', 1)):
            b.append((f'leg_{pos}_{side}', (0.02 * sx, y, 0.04), (0.075 * sx, y + (0.02 if pos == 'f' else -0.02 if pos == 'h' else 0), 0.0), 'thorax'))
    return b


def build_beetle(model):
    c = model['colors']
    shell = make_material('shell', c[0], rough=0.25, metal=0.4)
    body = make_material('body', c[1], rough=0.5)
    glow = make_material('glow', c[2], rough=0.3, emissive=c[2], strength=0.8)
    arm = build_armature(model['id'], insect_bones(), 1.0)
    p = Part('body')
    p.sphere((0, -0.045, 0.048), (0.035, 0.06, 0.025), body, 'abdomen', seg=12, rings=6)
    p.sphere((0, 0.02, 0.055), (0.03, 0.025, 0.02), shell, 'thorax', seg=12, rings=6)
    p.sphere((0, 0.055, 0.05), (0.018, 0.018, 0.014), body, 'head', seg=10, rings=6)
    p.limb((0, 0.06, 0.06), (0, 0.075, 0.1), 0.006, 0.0, shell, 'head', seg=5)   # horn
    for sx, s in ((-1, 'l'), (1, 'r')):
        p.sphere((0.012 * sx, 0.068, 0.056), (0.004, 0.004, 0.004), glow, 'head', seg=6, rings=4)
        p.limb((0.012 * sx, 0.075, 0.045), (0.004 * sx, 0.1, 0.04), 0.004, 0.0, body, f'mandible_{s}', seg=4)
        p.limb((0.01 * sx, 0.065, 0.06), (0.03 * sx, 0.1, 0.075), 0.0015, 0.001, body, 'head', seg=4)   # antennae
        p.sphere((0.018 * sx, -0.045, 0.062), (0.02, 0.058, 0.014), shell, f'elytra_{s}', seg=10, rings=5)
        p.limb((0.005 * sx, 0.0, 0.074), (0.012 * sx, -0.095, 0.068), 0.003, 0.002, glow, f'elytra_{s}', seg=4)
        for pos, y in (('f', 0.03), ('m', 0.0), ('h', -0.03)):
            dy = 0.02 if pos == 'f' else -0.02 if pos == 'h' else 0
            knee = (0.05 * sx, y + dy * 0.5, 0.05)
            p.limb((0.02 * sx, y, 0.045), knee, 0.004, 0.003, body, f'leg_{pos}_{s}', seg=4)
            p.limb(knee, (0.075 * sx, y + dy, 0.002), 0.003, 0.0015, body, f'leg_{pos}_{s}', seg=4)
    p.finish(arm)
    add_socket(arm, 'socket_head', 'head', (0, 0.06, 0.07), 1.0)
    an = Animator(arm, 1.0)

    def idle(t):
        a = TAU * t
        return {'mandible_l': R(0, 0, -0.2 * max(0.0, math.sin(2 * a))), 'mandible_r': R(0, 0, 0.2 * max(0.0, math.sin(2 * a))),
                'head': R(0, 0, 0.15 * math.sin(a)), 'abdomen': R(0.03 * math.sin(2 * a)),
                'elytra_l': R(0, 0.06 * max(0.0, math.sin(a)) ** 8, 0), 'elytra_r': R(0, -0.06 * max(0.0, math.sin(a)) ** 8, 0)}

    def walk(t):
        p = {'thorax': RL(loc=(0, 0, 0.002 * math.cos(2 * TAU * t))), 'head': R(0, 0, 0.05 * math.sin(TAU * t))}
        for pos in ('f', 'm', 'h'):
            for side in ('l', 'r'):
                tri = (pos != 'm') == (side == 'l')   # tripod gait
                a = TAU * (t + (0.0 if tri else 0.5))
                sgn = -1 if side == 'l' else 1
                p[f'leg_{pos}_{side}'] = R(0, sgn * 0.25 * max(0.0, math.cos(a)), 0.35 * math.sin(a))
        return p
    an.clip('Idle', 60, idle, step=2)
    an.clip('Walk', 16, walk, step=1)
    return arm


# =========================================================================== hostile creatures: brute rig
def brute_clips(an, hover=0.0, heavy=1.0):
    """Idle / Walk / Attack_A / Hit / Death on the humanoid-compatible bone set."""
    def H(t):
        return (0, 0, hover * (1.0 + 0.15 * math.sin(TAU * t))) if hover else (0, 0, 0)

    def idle(t):
        b = math.sin(TAU * t)
        return {'root': RL(loc=H(t)), 'chest': R(0.04 * b), 'head': R(-0.03 * b, 0, 0.1 * math.sin(TAU * t + 1)),
                'upperarm_l': R(0.05 * b, 0.1), 'upperarm_r': R(0.05 * b, -0.1), 'lowerarm_l': R(0.3), 'lowerarm_r': R(0.3),
                'thigh_l': R(0.1 * b if hover else 0), 'thigh_r': R(-0.1 * b if hover else 0)}

    def walk(t):
        sn, cs = math.sin(TAU * t), math.cos(TAU * t)
        k = 0.35 if hover else 1.0
        return {'root': RL(loc=H(t)),
                'thigh_l': R(0.45 * k * sn), 'thigh_r': R(-0.45 * k * sn),
                'calf_l': R(-0.7 * k * max(0.0, cs) - (0.4 if hover else 0.08)), 'calf_r': R(-0.7 * k * max(0.0, -cs) - (0.4 if hover else 0.08)),
                'upperarm_l': R(-0.35 * sn), 'upperarm_r': R(0.35 * sn), 'lowerarm_l': R(0.35), 'lowerarm_r': R(0.35),
                'spine': R(-0.08 * heavy, 0, 0.08 * sn), 'chest': R(0, 0, -0.12 * sn), 'head': R(0.05),
                'pelvis': RL((0, 0, 0.06 * sn), (0, 0, -0.03 * heavy * (0.5 + 0.5 * math.cos(2 * TAU * t))))}

    def attack(t):
        wind = ease(t / 0.4) * (1 - ease((t - 0.4) / 0.12))
        hit = ease((t - 0.4) / 0.12) * (1 - ease((t - 0.65) / 0.35))
        return {'root': RL(loc=H(t)), 'spine': R(0.25 * wind - 0.35 * hit, 0, -0.3 * wind + 0.2 * hit),
                'chest': R(0.1 * wind - 0.2 * hit),
                'upperarm_r': R(2.4 * wind + 0.4 * hit, -0.3 * wind), 'lowerarm_r': R(0.8 * wind + 0.1 * hit),
                'upperarm_l': R(-0.4 * wind + 0.6 * hit), 'lowerarm_l': R(0.5),
                'thigh_l': R(0.3 * hit), 'calf_l': R(-0.3 * hit), 'thigh_r': R(-0.2 * hit),
                'pelvis': RL(loc=(0, 0.05 * hit, -0.04 * hit * heavy))}

    def hit(t):
        k = math.sin(math.pi * min(1.0, t / 0.3)) * (1 - ease((t - 0.3) / 0.7))
        return {'root': RL(loc=H(t)), 'spine': R(0.25 * k), 'chest': R(0.15 * k, 0, 0.1 * k), 'head': R(0.3 * k, 0, -0.2 * k),
                'upperarm_l': R(0.6 * k, 0.4 * k), 'upperarm_r': R(0.6 * k, -0.4 * k), 'lowerarm_l': R(0.6 * k), 'lowerarm_r': R(0.6 * k),
                'pelvis': RL(loc=(0, -0.06 * k, 0))}

    def death(t):
        k = ease(t / 0.75)
        if hover:  # wraith dissolves downwards and slumps forward
            return {'root': RL((-0.6 * k, 0, 0), (0, 0, hover * (1 - k))), 'spine': R(-0.5 * k), 'head': R(-0.6 * k),
                    'upperarm_l': R(0.3 * k, 0.6 * k), 'upperarm_r': R(0.3 * k, -0.6 * k), 'calf_l': R(-0.4), 'calf_r': R(-0.4)}
        return {'root': RL((1.45 * k, 0, 0), (0, 0, 0.12 * k)), 'spine': R(-0.2 * k), 'head': R(-0.4 * k),
                'upperarm_l': R(1.2 * k, 0.5 * k), 'upperarm_r': R(1.0 * k, -0.6 * k), 'lowerarm_l': R(0.4 * k), 'lowerarm_r': R(0.4 * k),
                'thigh_l': R(0.5 * k), 'calf_l': R(-0.8 * k), 'thigh_r': R(0.2 * k), 'calf_r': R(-0.3 * k)}

    an.clip('Idle', 90, idle, step=3)
    an.clip('Walk', 36 if heavy > 1 else 32, walk, step=2)
    an.clip('Attack_A', 36, attack, step=1)
    an.clip('Hit', 15, hit, step=1)
    an.clip('Death', 45, death, step=1)


def build_shardling(model):
    """Crystal golem: chunky stone body bristling with glowing crystal shards (1.6 m)."""
    c = model['colors']
    stone = make_material('stone', c[0], rough=0.85)
    crystal = make_material('crystal', c[1], rough=0.15, metal=0.1, emissive=c[1], strength=0.6)
    dark = make_material('core', c[2], rough=0.6)
    glow = make_material('glow', c[3], rough=0.2, emissive=c[3], strength=1.5)
    s = model.get('heightMeters', 1.6) / 1.8
    arm = build_armature(model['id'], HUMANOID_BONES, s)
    p = Part('body', s)
    p.sphere((0, 0, 1.3), (0.3, 0.2, 0.24), stone, 'chest', seg=8, rings=6)
    p.sphere((0, 0, 1.08), (0.22, 0.16, 0.14), stone, 'spine', seg=8, rings=5)
    p.sphere((0, 0, 0.95), (0.2, 0.14, 0.11), dark, 'pelvis', seg=8, rings=5)
    p.sphere((0, 0.03, 1.62), (0.13, 0.13, 0.12), stone, 'head', seg=8, rings=6)
    p.box((0, 0.14, 1.63), (0.16, 0.03, 0.035), glow, 'head')                 # eye slit
    p.sphere((0, 0.17, 1.3), (0.07, 0.04, 0.07), glow, 'chest', seg=8, rings=5)  # heart crystal
    for side, sx in (('l', -1), ('r', 1)):
        p.sphere((0.3 * sx, 0, 1.42), (0.13, 0.12, 0.11), stone, f'shoulder_{side}', seg=8, rings=5)
        p.limb((0.22 * sx, 0, 1.42), (0.38 * sx, 0, 1.16), 0.09, 0.075, stone, f'upperarm_{side}', seg=7)
        p.limb((0.38 * sx, 0, 1.16), (0.52 * sx, 0, 0.95), 0.085, 0.1, dark, f'lowerarm_{side}', seg=7)
        p.sphere((0.56 * sx, 0, 0.88), (0.11, 0.1, 0.1), stone, f'hand_{side}', seg=8, rings=5)
        p.limb((0.1 * sx, 0, 0.95), (0.11 * sx, 0, 0.52), 0.1, 0.085, stone, f'thigh_{side}', seg=7)
        p.limb((0.11 * sx, 0, 0.52), (0.11 * sx, 0, 0.1), 0.08, 0.1, dark, f'calf_{side}', seg=7)
        p.box((0.11 * sx, 0.05, 0.05), (0.16, 0.26, 0.1), stone, f'foot_{side}')
        # crystal clusters on shoulders and forearms
        for k in range(5):
            a = k * 1.25
            base = Vector((0.3 * sx + 0.05 * math.cos(a), 0.05 * math.sin(a), 1.5))
            p.limb(tuple(base), tuple(base + Vector((0.12 * sx + 0.05 * math.cos(a), 0.06 * math.sin(a), 0.22 - 0.03 * k))), 0.035, 0.0, crystal, f'shoulder_{side}', seg=5)
        for k in range(3):
            base = Vector((0.45 * sx, -0.06, 1.06 - 0.06 * k))
            p.limb(tuple(base), tuple(base + Vector((0.08 * sx, -0.12, 0.05))), 0.025, 0.0, crystal, f'lowerarm_{side}', seg=5)
    for k in range(9):  # back ridge
        a = (k - 4) * 0.3
        base = Vector((0.12 * math.sin(a), -0.17, 1.15 + 0.05 * (4 - abs(k - 4))))
        p.limb(tuple(base), tuple(base + Vector((0.08 * math.sin(a), -0.18, 0.12 + 0.03 * (4 - abs(k - 4))))), 0.04, 0.0, crystal, 'chest' if k % 2 else 'spine', seg=5)
    for k in range(4):  # crown
        a = (k - 1.5) * 0.5
        base = Vector((0.08 * math.sin(a), -0.02, 1.72))
        p.limb(tuple(base), tuple(base + Vector((0.06 * math.sin(a), -0.03, 0.16))), 0.028, 0.0, crystal, 'head', seg=5)
    p.finish(arm)
    add_socket(arm, 'socket_head', 'head', (0, 0, 1.78), s)
    add_socket(arm, 'socket_hand_r', 'hand_r', (0.56, 0, 0.86), s)
    brute_clips(Animator(arm, s), heavy=1.3)
    return arm


def build_bogwraith(model):
    """Hovering swamp wraith: tattered robe, hood with glowing eyes, long claws (1.9 m)."""
    c = model['colors']
    robe = make_material('robe', c[0], rough=0.9, double_sided=True)
    moss = make_material('moss', c[1], rough=0.9, double_sided=True)
    bone = make_material('bone', c[2], rough=0.5)
    glow = make_material('glow', c[3], rough=0.2, emissive=c[3], strength=2.0)
    s = model.get('heightMeters', 1.9) / 1.8
    arm = build_armature(model['id'], HUMANOID_BONES, s)
    p = Part('body', s)
    p.limb((0, 0, 1.45), (0, 0, 0.95), 0.2, 0.28, robe, 'chest', seg=14)
    p.limb((0, 0, 1.05), (0, 0, 0.9), 0.24, 0.3, robe, 'spine', seg=14)
    p.sphere((0, 0.0, 1.62), (0.15, 0.16, 0.17), robe, 'head', seg=12, rings=8)        # hood
    p.sphere((0, 0.09, 1.6), (0.1, 0.06, 0.11), bone, 'head', seg=10, rings=6)          # skull face
    for sx in (-1, 1):
        p.sphere((0.04 * sx, 0.145, 1.62), (0.022, 0.01, 0.016), glow, 'head', seg=8, rings=4)
    p.sphere((0, 0.11, 1.52), (0.06, 0.03, 0.03), glow, 'head', seg=8, rings=4)          # glowing maw
    for i in range(12):  # tattered skirt strips (on thighs/calves -> they trail when moving)
        a = TAU * i / 12
        side = 'l' if math.cos(a) < 0 else 'r'
        top = Vector((0.26 * math.cos(a), 0.26 * math.sin(a), 0.92))
        mid = Vector((0.3 * math.cos(a), 0.3 * math.sin(a) - 0.04, 0.55))
        bot = Vector((0.24 * math.cos(a), 0.24 * math.sin(a) - 0.12, 0.2 + 0.08 * (i % 3)))
        m = moss if i % 3 == 0 else robe
        p.limb(tuple(top), tuple(mid), 0.08, 0.06, m, f'thigh_{side}', seg=4, flat=(1.0, 0.3))
        p.limb(tuple(mid), tuple(bot), 0.06, 0.0, m, f'calf_{side}', seg=4, flat=(1.0, 0.3))
    for side, sx in (('l', -1), ('r', 1)):
        p.sphere((0.2 * sx, 0, 1.42), (0.09, 0.09, 0.07), robe, f'shoulder_{side}', seg=8, rings=5)
        p.limb((0.18 * sx, 0, 1.42), (0.36 * sx, 0, 1.18), 0.07, 0.09, robe, f'upperarm_{side}', seg=8)
        p.limb((0.36 * sx, 0, 1.18), (0.52 * sx, 0, 0.97), 0.1, 0.13, robe, f'lowerarm_{side}', seg=8)   # wide sleeve
        p.limb((0.5 * sx, 0, 1.0), (0.55 * sx, 0, 0.92), 0.025, 0.02, bone, f'hand_{side}', seg=6)
        for k in (-1, 0, 1):
            p.limb((0.55 * sx, 0.02 * k, 0.92), (0.62 * sx, 0.05 * k + 0.03, 0.74), 0.01, 0.0, bone, f'hand_{side}', seg=4)
        for k in range(3):   # moss drips on sleeves
            p.limb((0.42 * sx + 0.04 * k * sx, 0.05 * (k - 1), 1.05 - 0.05 * k), (0.44 * sx + 0.04 * k * sx, 0.05 * (k - 1), 0.82 - 0.05 * k), 0.025, 0.0, moss, f'lowerarm_{side}', seg=4)
    for k in range(6):  # swamp wisps orbiting the body
        a = TAU * k / 6
        p.sphere((0.42 * math.cos(a), 0.42 * math.sin(a), 0.6 + 0.12 * (k % 2)), (0.03, 0.03, 0.03), glow, 'spine', seg=6, rings=4)
    p.finish(arm)
    add_socket(arm, 'socket_head', 'head', (0, 0, 1.8), s)
    add_socket(arm, 'socket_hand_r', 'hand_r', (0.58, 0.03, 0.82), s)
    brute_clips(Animator(arm, s), hover=0.18, heavy=0.8)
    return arm


# =========================================================================== items: rigless armor & consumables
def _static(model, part, attach_pos):
    ob = part.finish(None)
    ob['category'] = model['category']
    ob['facing'] = '-Z'
    for k in ('slot', 'attachSocket', 'attachBone', 'mirrorFor'):
        if model.get(k):
            ob[k] = model[k]
    add_mesh_socket(ob, 'socket_attach', attach_pos)
    return [ob]


def item_helmet(model):
    c = model['colors']
    metal = make_material('steel', c[0], rough=0.3, metal=0.85)
    trim = make_material('trim', c[1], rough=0.35, metal=0.9)
    glow = make_material('visor', c[2], rough=0.2, emissive=c[2], strength=1.5)
    p = Part('helmet')
    # avatar head sphere: center (0,0.01,1.67) r~0.13 -> item-local = avatar - (0,0,1.5)
    p.sphere((0, 0.0, 0.18), (0.15, 0.155, 0.16), metal, 'root', seg=16, rings=10)
    p.torus((0, 0, 0.1), 0.15, 0.015, trim, 'root', maj=20, mino=5)
    p.box((0, 0.145, 0.18), (0.19, 0.03, 0.05), glow, 'root')
    for sx in (-1, 1):
        p.box((0.14 * sx, 0.02, 0.11), (0.03, 0.12, 0.12), metal, 'root')           # cheek guards
        p.limb((0.12 * sx, -0.02, 0.28), (0.24 * sx, -0.1, 0.42), 0.03, 0.0, trim, 'root', seg=5)   # horns
    p.limb((0, 0.08, 0.33), (0, -0.2, 0.36), 0.03, 0.005, trim, 'root', seg=6, flat=(0.3, 1.0))      # crest
    return _static(model, p, (0, 0.0, 0.32))   # aligns with avatar socket_head (top of head)


def item_chestplate(model):
    c = model['colors']
    metal = make_material('steel', c[0], rough=0.3, metal=0.85)
    trim = make_material('trim', c[1], rough=0.35, metal=0.9)
    glow = make_material('core', c[2], rough=0.2, emissive=c[2], strength=1.5)
    strap = make_material('leather', c[3] if len(c) > 3 else '#5c3b22', rough=0.8)
    p = Part('chestplate')
    # avatar chest: center (0,0,1.33) -> item-local z = avatar z - 1.0
    p.sphere((0, 0.0, 0.34), (0.23, 0.15, 0.2), metal, 'root', seg=14, rings=8)
    p.sphere((0, 0.0, 0.14), (0.19, 0.13, 0.1), strap, 'root', seg=12, rings=6)
    p.box((0, 0.15, 0.34), (0.14, 0.02, 0.12), glow, 'root')
    for sx in (-1, 1):
        p.sphere((0.22 * sx, 0, 0.44), (0.1, 0.1, 0.07), trim, 'root', seg=10, rings=6)     # pauldrons
        p.sphere((0.24 * sx, 0, 0.47), (0.07, 0.07, 0.04), metal, 'root', seg=10, rings=5)
    p.torus((0, 0, 0.2), 0.19, 0.012, trim, 'root', maj=20, mino=4)
    return _static(model, p, (0, 0, 0.25))   # aligns with avatar chest bone head (0,0,1.25)


def item_gauntlets(model):
    c = model['colors']
    metal = make_material('steel', c[0], rough=0.3, metal=0.85)
    trim = make_material('trim', c[1], rough=0.35, metal=0.9)
    glow = make_material('rune', c[2], rough=0.2, emissive=c[2], strength=1.5)
    p = Part('gauntlet_r')
    # right forearm (0.36,0,1.18)->(0.52,0,0.97), hand at (0.55,0,0.93); item-local = avatar - (0.4,0,0.85)
    a, b = Vector((0.0, 0, 0.29)), Vector((0.12, 0, 0.12))
    p.limb(tuple(a), tuple(b), 0.05, 0.045, metal, 'root', seg=10)
    p.torus(tuple(a.lerp(b, 0.05)), 0.052, 0.01, trim, 'root', maj=14, mino=4)
    p.sphere((0.15, 0, 0.08), (0.05, 0.04, 0.06), metal, 'root', seg=10, rings=6)
    p.box((0.06, 0.045, 0.2), (0.05, 0.012, 0.05), glow, 'root', rot=(0, 0.9, 0))
    for k in (-1, 0, 1, 2):
        p.limb((0.16, 0.02 * k - 0.01, 0.05), (0.19, 0.02 * k - 0.01, 0.0), 0.012, 0.008, trim, 'root', seg=5)
    return _static(model, p, (0.16, 0, 0.07))   # aligns with avatar socket_hand_r (0.56,0,0.92)


def item_boots(model):
    c = model['colors']
    leather = make_material('leather', c[0], rough=0.8)
    metal = make_material('steel', c[1], rough=0.3, metal=0.85)
    glow = make_material('rune', c[2], rough=0.2, emissive=c[2], strength=1.2)
    p = Part('boot_r')
    # right foot: boot box at (0.1,0.06,0.035); item-local = avatar - (0.1,0,0)
    p.box((0, 0.065, 0.04), (0.12, 0.27, 0.08), leather, 'root')
    p.limb((0, 0, 0.06), (0, 0, 0.3), 0.065, 0.07, leather, 'root', seg=10)
    p.torus((0, 0, 0.3), 0.07, 0.012, metal, 'root', maj=14, mino=4)
    p.box((0, 0.17, 0.05), (0.125, 0.07, 0.09), metal, 'root')         # toe cap
    p.box((0, 0.06, 0.2), (0.02, 0.012, 0.12), glow, 'root', rot=(0, 0, 0))
    p.box((0, 0.07, 0.005), (0.13, 0.28, 0.01), metal, 'root')        # sole
    return _static(model, p, (0, 0, 0.09))   # aligns with avatar foot_r bone head (0.1,0,0.09)


def item_shield(model):
    c = model['colors']
    wood = make_material('face', c[0], rough=0.6)
    metal = make_material('rim', c[1], rough=0.3, metal=0.9)
    glow = make_material('emblem', c[2], rough=0.2, emissive=c[2], strength=1.5)
    p = Part('shield')
    # round shield facing outward (+X side away from avatar's left hand = -X); disc normal along X
    p.limb((-0.03, 0, 0.36), (0.0, 0, 0.36), 0.32, 0.32, wood, 'root', seg=20)
    rtorus(p, (-0.015, 0, 0.36), 0.32, 0.02, metal, 'root', rot=(0, math.pi / 2, 0), maj=24, mino=4)
    p.limb((-0.06, 0, 0.36), (-0.03, 0, 0.36), 0.08, 0.1, metal, 'root', seg=12)    # boss
    p.limb((-0.09, 0, 0.36), (-0.06, 0, 0.36), 0.0, 0.06, glow, 'root', seg=12)
    p.box((0.03, 0, 0.36), (0.03, 0.04, 0.2), metal, 'root')                         # handle (inside)
    return _static(model, p, (0.045, 0, 0.36))  # aligns with avatar socket_hand_l


def item_potion(model):
    c = model['colors']
    glass = make_material('glass', c[0], rough=0.05, double_sided=True)
    liquid = make_material('liquid', c[1], rough=0.2, emissive=c[1], strength=1.2)
    cork = make_material('cork', c[2], rough=0.9)
    p = Part('potion')
    p.sphere((0, 0, 0.075), (0.07, 0.07, 0.07), glass, 'root', seg=16, rings=10)
    p.sphere((0, 0, 0.065), (0.06, 0.06, 0.05), liquid, 'root', seg=14, rings=8)
    p.limb((0, 0, 0.13), (0, 0, 0.19), 0.025, 0.022, glass, 'root', seg=10)
    p.limb((0, 0, 0.185), (0, 0, 0.22), 0.026, 0.022, cork, 'root', seg=10)
    p.torus((0, 0, 0.17), 0.026, 0.006, cork, 'root', maj=12, mino=4)
    return _static(model, p, (0, 0, 0.1))


def item_food(model):
    c = model['colors']
    crust = make_material('crust', c[0], rough=0.8)
    meat = make_material('meat', c[1], rough=0.6)
    bone = make_material('bone', c[2], rough=0.5)
    p = Part('food')
    p.sphere((0, 0, 0.06), (0.075, 0.12, 0.055), meat, 'root', seg=14, rings=8, rot=(0, 0, 0.3))   # roast drumstick
    p.sphere((0, 0, 0.068), (0.068, 0.11, 0.05), crust, 'root', seg=14, rings=8, rot=(0, 0, 0.3))
    a = Vector((0.03, -0.09, 0.06))
    b = a + Vector((0.04, -0.12, 0.0))
    p.limb(tuple(a), tuple(b), 0.016, 0.014, bone, 'root', seg=8)
    for sx in (-1, 1):
        p.sphere(tuple(b + Vector((0.015 * sx, 0, 0))), (0.02, 0.02, 0.018), bone, 'root', seg=8, rings=5)
    return _static(model, p, (0.05, -0.15, 0.06))   # grip on the bone end


def item_scroll(model):
    c = model['colors']
    paper = make_material('paper', c[0], rough=0.9, double_sided=True)
    wood = make_material('rod', c[1], rough=0.6)
    seal = make_material('seal', c[2], rough=0.3, emissive=c[2], strength=0.8)
    p = Part('scroll')
    p.limb((-0.12, 0, 0.035), (0.12, 0, 0.035), 0.033, 0.033, paper, 'root', seg=14)
    for sx in (-1, 1):
        p.limb((0.12 * sx, 0, 0.035), (0.15 * sx, 0, 0.035), 0.014, 0.014, wood, 'root', seg=8)
        p.sphere((0.155 * sx, 0, 0.035), (0.02, 0.02, 0.02), wood, 'root', seg=8, rings=5)
    rtorus(p, (0, 0, 0.035), 0.036, 0.006, seal, 'root', rot=(0, math.pi / 2, 0), maj=16, mino=4)
    p.sphere((0, 0.03, 0.045), (0.022, 0.008, 0.022), seal, 'root', seg=10, rings=5)
    p.box((0, 0.09, 0.002), (0.2, 0.12, 0.003), paper, 'root')   # unrolled tongue
    return _static(model, p, (0, 0, 0.035))


# =========================================================================== relics: root + spin rig
RELIC_BONES = [('root', (0, 0, 0), (0, 0.1, 0), None), ('spin', (0, 0, 0.05), (0, 0, 0.25), 'root')]


def relic_spin(an, period=60, bob=0.02):
    def spin(t):
        return {'spin': RL((0, 0, TAU * t), (0, 0, bob * (0.5 + 0.5 * math.sin(TAU * t))))}
    an.clip('Spin', period, spin, step=1)


def build_relic(model, shape):
    c = model['colors']
    arm = build_armature(model['id'], RELIC_BONES, 1.0)
    main = make_material('main', c[0], rough=0.15, metal=0.2, emissive=c[0], strength=0.8)
    gold = make_material('gold', c[1], rough=0.3, metal=0.95)
    glow = make_material('glow', c[2], rough=0.2, emissive=c[2], strength=2.0)
    p = Part('relic')
    if shape == 'crystal':
        p.limb((0, 0, 0.2), (0, 0, 0.42), 0.08, 0.0, main, 'spin', seg=6)
        p.limb((0, 0, 0.2), (0, 0, 0.06), 0.08, 0.0, main, 'spin', seg=6)
        for k in range(3):
            a = TAU * k / 3
            base = Vector((0.05 * math.cos(a), 0.05 * math.sin(a), 0.16))
            p.limb(tuple(base), tuple(base + Vector((0.06 * math.cos(a), 0.06 * math.sin(a), 0.1))), 0.025, 0.0, glow, 'spin', seg=5)
        p.torus((0, 0, 0.2), 0.13, 0.008, gold, 'spin', maj=24, mino=4)
        p.limb((0, 0, 0.0), (0, 0, 0.02), 0.09, 0.07, gold, 'root', seg=8)     # static pedestal
    elif shape == 'amulet':
        rtorus(p, (0, 0, 0.2), 0.08, 0.012, gold, 'spin', rot=(math.pi / 2, 0, 0), maj=24, mino=5)
        p.sphere((0, 0, 0.2), (0.04, 0.02, 0.05), main, 'spin', seg=10, rings=6)
        p.sphere((0, 0, 0.2), (0.022, 0.024, 0.028), glow, 'spin', seg=8, rings=5)
        p.limb((0, 0, 0.29), (0, 0, 0.42), 0.005, 0.005, gold, 'spin', seg=4)  # chain stub
        p.limb((0, 0, 0.0), (0, 0, 0.02), 0.07, 0.05, gold, 'root', seg=8)
    else:  # artifact: armillary orb
        p.sphere((0, 0, 0.22), (0.07, 0.07, 0.07), glow, 'spin', seg=12, rings=8)
        p.torus((0, 0, 0.22), 0.12, 0.008, gold, 'spin', maj=24, mino=4)
        rtorus(p, (0, 0, 0.22), 0.1, 0.008, main, 'spin', rot=(math.pi / 2, 0.6, 0), maj=24, mino=4)
        for k in range(4):
            a = TAU * k / 4
            p.sphere((0.15 * math.cos(a), 0.15 * math.sin(a), 0.22), (0.015, 0.015, 0.015), main, 'spin', seg=6, rings=4)
        p.limb((0, 0, 0.0), (0, 0, 0.03), 0.08, 0.06, gold, 'root', seg=8)
        p.limb((0, 0, 0.03), (0, 0, 0.12), 0.015, 0.015, gold, 'root', seg=6)
    p.finish(arm)
    arm['rigFamily'] = 'nexo-relic-v1'
    for k in ('slot', 'attachSocket'):
        if model.get(k):
            arm[k] = model[k]
    add_socket(arm, 'socket_attach', 'root', (0, 0, 0.0), 1.0)
    relic_spin(Animator(arm, 1.0))
    return arm


BUILDERS = {
    'fauna-fox': build_fox, 'fauna-frog': build_frog, 'fauna-bird': build_bird, 'fauna-beetle': build_beetle,
    'enemy-shardling': build_shardling, 'enemy-bogwraith': build_bogwraith,
    'item-helmet': item_helmet, 'item-chestplate': item_chestplate, 'item-gauntlets': item_gauntlets,
    'item-boots': item_boots, 'item-shield': item_shield,
    'item-potion': item_potion, 'item-food': item_food, 'item-scroll': item_scroll,
    'item-crystal': lambda m: build_relic(m, 'crystal'), 'item-amulet': lambda m: build_relic(m, 'amulet'),
    'item-artifact': lambda m: build_relic(m, 'artifact'),
}


def build(model, cfg, repo):
    res = BUILDERS[model['id']](model)
    if res is not None and getattr(res, 'type', '') == 'ARMATURE':
        res['rigFamily'] = model['rig']
        res['facing'] = '-Z'
        res['category'] = model['category']
    return res

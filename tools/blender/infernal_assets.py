"""Authored demon anatomy and forged weapons, in metres, Blender +Y forward.

Demons share the existing brute bone contract and its five combat clips.
Weapons are closed static meshes with a socket at their grip, not combat logic.
"""
import math
from mathutils import Vector
import build_models as bm
from build_models import Part, make_material, build_armature, HUMANOID_BONES, Animator, add_socket
from nexo_batch2 import brute_clips, _static
from precision_geometry import panel


def curve(part, points, radii, material, bone, segments=8):
    """Closed swept tube, with shared ring positions and a tapered curved tip."""
    rings = []
    for i, point in enumerate(points):
        tangent = Vector(points[min(i+1, len(points)-1)])-Vector(points[max(i-1, 0)])
        tangent.normalize()
        across = tangent.cross(Vector((0, 1, 0))).normalized()
        up = tangent.cross(across).normalized()
        rings.append([tuple(Vector(point)+radii[i]*(math.cos(j*math.tau/segments)*across+math.sin(j*math.tau/segments)*up)) for j in range(segments)])
    for i in range(len(rings)-1):
        for j in range(segments):
            k = (j+1)%segments
            part.poly([rings[i][j],rings[i][k],rings[i+1][k],rings[i+1][j]], [{bone:1}]*4, material, smooth=True)
    part.poly(list(reversed(rings[0])), [{bone:1}]*segments, material)
    part.poly(rings[-1], [{bone:1}]*segments, material)


def materials(model):
    skin = make_material('infernal skin', model['colors'][0], rough=.73)
    from lifelike_details import surface_material
    surface_material(skin, 'warm skin')
    horn = make_material('horn', model['colors'][1], rough=.52)
    metal = make_material('steel armor', '#4c535c', rough=.36, metal=.84)
    from overdrive_surfaces import apply
    apply(metal, 'steel armor')
    glow = make_material('ember eyes', model['colors'][2], rough=.35, emissive=model['colors'][2], strength=.6)
    return skin, horn, metal, glow


def anatomy(part, sections, material, segments=20):
    """One closed skin surface with blended weights through bending joints."""
    rings=[]
    for i,(point,rx,ry,weights) in enumerate(sections):
        before=Vector(sections[max(0,i-1)][0]);after=Vector(sections[min(len(sections)-1,i+1)][0])
        tangent=(after-before).normalized()
        across=tangent.cross(Vector((0,1,0))).normalized()
        forward=tangent.cross(across).normalized()
        rings.append([tuple(Vector(point)+across*rx*math.cos(j*math.tau/segments)+forward*ry*math.sin(j*math.tau/segments)) for j in range(segments)])
    for i in range(len(rings)-1):
        for j in range(segments):
            k=(j+1)%segments
            part.poly([rings[i][j],rings[i][k],rings[i+1][k],rings[i+1][j]], [sections[i][3]]*2+[sections[i+1][3]]*2,material,smooth=True)
    part.poly(list(reversed(rings[0])),[sections[0][3]]*segments,material,smooth=True)
    part.poly(rings[-1],[sections[-1][3]]*segments,material,smooth=True)


def demon(model):
    skin, horn, metal, glow = materials(model)
    scale = model['heightMeters']/1.98  # Horn tips included, unlike body-only height.
    arm = build_armature(model['id'], HUMANOID_BONES, scale)
    arm['rigFamily'] = model['rig'];arm['category'] = 'creature';arm['facing'] = '-Z'
    p = Part('body', scale)
    archon = model['id'].endswith('archon')
    # Tapered trunk with separate pectorals, abdominal wall and lateral ribs.
    anatomy(p,[((0,0,.89),.14,.10,{'pelvis':1}),((0,0,.97),.17,.12,{'pelvis':.7,'spine':.3}),
        ((0,0,1.08),.155,.12,{'spine':1}),((0,0,1.20),.195,.14,{'spine':.5,'chest':.5}),
        ((0,0,1.32),.25,.155,{'chest':1}),((0,0,1.40),.245,.14,{'chest':1}),
        ((0,0,1.46),.17,.10,{'chest':.7,'neck':.3})],skin,32)
    for sign in [-1,1]:
        p.sphere((sign*.115,.092,1.34),(.115,.067,.105),skin,'chest',seg=10,rings=6)
        for row in range(3):
            p.sphere((sign*.05,.108,1.05+row*.073),(.047,.026,.038),skin,'spine' if row<2 else 'chest',seg=10,rings=6)
        for row in range(4):
            curve(p,[(sign*.21,.01,1.37-row*.056),(sign*.19,.102,1.36-row*.056),(sign*.12,.133,1.34-row*.056)],[.014,.012,.004],horn,'chest')
    p.limb((0,0,1.43),(0,.01,1.58),.078,.067,skin,'neck')
    p.sphere((0,.01,1.65),(.115,.105,.142),skin,'head',seg=16,rings=10)
    p.sphere((0,.088,1.57),(.08,.068,.053),skin,'head',seg=10,rings=6)
    p.limb((0,.13,1.65),(0,.159,1.59),.026,.014,skin,'head')
    for sign in [-1,1]:
        p.sphere((sign*.049,.106,1.665),(.037,.014,.018),metal,'head',seg=12,rings=6)
        p.sphere((sign*.049,.117,1.665),(.022,.009,.009),glow,'head',seg=12,rings=6)
        curve(p,[(sign*.016,.131,1.71),(sign*.06,.132,1.70),(sign*.10,.09,1.69)],[.017,.021,.008],skin,'head')
        curve(p,[(sign*.075,-.015,1.73),(sign*.135,-.045,1.82),(sign*.17,-.095,1.92),(sign*.12,-.14,1.98)],[.045,.034,.02,.0015],horn,'head',12)
        if archon:
            curve(p,[(sign*.10,-.03,1.66),(sign*.21,-.08,1.70),(sign*.24,-.13,1.79)],[.035,.022,.0015],horn,'head')
        for tooth in range(3):
            p.limb((sign*(.018+tooth*.018),.145,1.58),(sign*(.018+tooth*.018),.15,1.56),.006,.001,horn,'head')
    for side, sign in [('l',-1),('r',1)]:
        anatomy(p,[((sign*.22,0,1.43),.085,.09,{'shoulder_'+side:1}),
            ((sign*.28,0,1.37),.10,.095,{'shoulder_'+side:.25,'upperarm_'+side:.75}),
            ((sign*.33,.005,1.27),.083,.085,{'upperarm_'+side:1}),
            ((sign*.38,0,1.17),.06,.06,{'upperarm_'+side:.5,'lowerarm_'+side:.5}),
            ((sign*.43,.005,1.09),.071,.065,{'lowerarm_'+side:1}),
            ((sign*.52,0,.95),.045,.048,{'lowerarm_'+side:1})],skin)
        panel(p,(sign*.43,-.03,1.085),(.13,.11,.23),metal,'lowerarm_'+side,horn)
        p.sphere((sign*.55,.01,.89),(.068,.057,.085),skin,'hand_'+side,seg=10,rings=6)
        for finger in range(3):
            x = sign*(.50+finger*.046)
            curve(p,[(x,.025,.89),(x+sign*.015,.07,.82),(x+sign*.01,.10,.79)],[.018,.013,.002],horn,'hand_'+side)
        anatomy(p,[((sign*.10,0,.94),.09,.10,{'thigh_'+side:1}),
            ((sign*.11,.005,.76),.095,.10,{'thigh_'+side:1}),
            ((sign*.11,0,.53),.058,.058,{'thigh_'+side:.5,'calf_'+side:.5}),
            ((sign*.11,-.022,.35),.067,.061,{'calf_'+side:1}),
            ((sign*.11,-.025,.13),.043,.044,{'calf_'+side:1})],skin)
        p.sphere((sign*.11,.015,.54),(.072,.08,.075),horn,'calf_'+side,seg=12,rings=7)
        # A split hoof, two distinct closed toes and a narrow central cleft.
        for toe in [-1,1]:
            panel(p,(sign*.11+toe*.038,.053,.061),(.069,.21,.12),metal,'foot_'+side,horn)
        for layer in range(3 if archon else 2):
            panel(p,(sign*(.24+layer*.022),-.01,1.48+layer*.035),(.22-layer*.025,.21,.055),metal,'shoulder_'+side,horn)
        curve(p,[(sign*.28,-.025,1.52),(sign*.34,-.10,1.64),(sign*.38,-.15,1.67)],[.028,.018,.0015],horn,'shoulder_'+side)
    for row in range(4):
        panel(p,(0,-.124,1.39-row*.09),(.12,.055,.068),metal,'chest' if row<2 else 'spine',horn)
    panel(p,(0,.125,.92),(.25,.045,.10),metal,'pelvis',horn)
    p.finish(arm)
    add_socket(arm,'socket_head','head',(0,0,1.80),scale)
    add_socket(arm,'socket_hand_r','hand_r',(.56,0,.86),scale)
    brute_clips(Animator(arm,scale), heavy=1.5 if archon else 1.1)


def weapon(model):
    steel = make_material('steel armor','#89949e',rough=.32,metal=.85)
    from overdrive_surfaces import apply
    apply(steel,'steel armor')
    edge = make_material('honed edge','#d7dce0',rough=.23,metal=.9)
    leather = make_material('dark leather','#342a26',rough=.8)
    inlay = make_material('engraved ember',model['colors'][0],rough=.4,emissive=model['colors'][0],strength=.25)
    p = Part('forged_weapon')
    sword = model['id']=='item-riftblade'
    if sword:
        # Diamond cross section: distinct edge bevels, ridge and tapered point.
        rings=[]
        for z,width,thickness in [(.14,.105,.025),(.25,.095,.024),(.95,.065,.018),(1.18,.002,.001)]:
            rings.append([(-width,0,z),(0,-thickness,z),(width,0,z),(0,thickness,z)])
        for row in range(3):
            for j in range(4):
                k=(j+1)%4
                p.poly([rings[row][j],rings[row][k],rings[row+1][k],rings[row+1][j]],[{'root':1}]*4,edge if j%2 else steel)
        p.poly(list(reversed(rings[0])),[{'root':1}]*4,steel)
        p.poly(rings[-1],[{'root':1}]*4,edge)
        for sign in [-1,1]:
            curve(p,[(0,0,.13),(sign*.16,0,.10),(sign*.23,0,.16)],[.04,.025,.015],steel,'root')
            p.limb((0,sign*.026,.28),(0,sign*.020,.86),.005,.003,inlay,'root')
        p.limb((0,0,-.22),(0,0,.10),.027,.027,leather,'root')
        for i in range(12):p.torus((0,0,-.20+i*.023),.028,.003,steel,'root',maj=16,mino=4)
        p.sphere((0,0,-.255),(.042,.032,.047),steel,'root',seg=12,rings=7)
    else:
        p.limb((0,0,-.55),(0,0,.72),.024,.021,steel,'root')
        p.limb((0,0,-.14),(0,0,.16),.027,.027,leather,'root')
        for i in range(11):p.torus((0,0,-.13+i*.027),.028,.0025,edge,'root',maj=16,mino=4)
        # Closed crescent head: broad face inset between sharpened front/back edges.
        outline=[(-.02,.63),(.12,.71),(.32,.88),(.33,1.13),(.18,1.27),(.22,1.02),(.14,.89),(-.02,.86)]
        for sign in [-1,1]:
            front=[(x,sign*.018,z) for x,z in outline]
            p.poly(front if sign>0 else list(reversed(front)),[{'root':1}]*len(front),steel)
        for i in range(len(outline)):
            j=(i+1)%len(outline);x,z=outline[i];xx,zz=outline[j]
            p.poly([(x,-.018,z),(xx,-.018,zz),(xx,.018,zz),(x,.018,z)],[{'root':1}]*4,edge)
        for z in [.68,.78,.86]:
            p.sphere((.04,.023,z),(.012,.008,.012),edge,'root',seg=8,rings=5)
        p.limb((.13,.023,.90),(.22,.023,1.07),.005,.003,inlay,'root')
        p.limb((0,0,-.56),(0,0,-.66),.032,.002,edge,'root')
    offset = .31 if sword else .67
    for vertex in p.bm.verts:vertex.co.z += offset
    return _static(model,p,(0,0,offset))


def build(model):
    return demon(model) if model['category']=='creature' else weapon(model)

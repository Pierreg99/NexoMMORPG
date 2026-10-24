"""Original armored humanoid geometry, shared by the explorer and both Scouts.

Anatomical proportions, shaped plate shells, articulated hands, boot treads,
separate fasteners and a folded mantle replace the earlier box composition.
"""
import math
from precision_geometry import panel, sleeve

def armored_parts(Part, mats, bones=None, scale=1, mini=False):
    bones = bones or {}
    bone = lambda name: bones.get(name, name)
    parts = {name: Part(name, scale) for name in ['slot_head','slot_hair','slot_torso','slot_legs','slot_boots','slot_accessory','slot_aura']}
    steel, cloth, gold = mats['armor'], mats['cloth'], mats['trim']
    leather, glass = mats.get('leather',cloth), mats.get('glass',gold)
    def sphere(p, loc, size, mat, joint, **kw):
        p.sphere(loc,size,mat,bone(joint),**kw)
    def limb(p,a,b,r0,r1,mat,joint,**kw):
        p.limb(a,b,r0,r1,mat,bone(joint),**kw)
    def stud(p,loc,joint,r=.0055):
        sphere(p,loc,(r,r,r),gold,joint,seg=6,rings=4)
    head=parts['slot_head']; head_factor=1.18 if mini else 1
    precision=head.blocky is None
    def plate(p,at,size,mat,joint,rim=None,rot=(0,0,0)):
        panel(p,at,size,mat,bone(joint),rim,rot)
    if precision:
        # A tapered, closed twelve-sided crown follows the skull and narrows at the jaw.
        rings=[]
        for z,rx,ry in [(1.55,.075,.083),(1.60,.11,.107),(1.70,.116,.125),(1.775,.10,.105),(1.81,.065,.073)]:
            rings.append([(rx*head_factor*math.cos(i*math.tau/12),ry*head_factor*math.sin(i*math.tau/12),1.68+(z-1.68)*head_factor) for i in range(12)])
        for row in range(len(rings)-1):
            for i in range(12):
                j=(i+1)%12
                head.poly([rings[row][i],rings[row][j],rings[row+1][j],rings[row+1][i]],[{bone('head'):1}]*4,steel)
        head.poly(list(reversed(rings[0])),[{bone('head'):1}]*12,steel)
        head.poly(rings[-1],[{bone('head'):1}]*12,steel)
    else:sphere(head,(0,0,1.68),(.116*head_factor,.132*head_factor,.142*head_factor),steel,'head',seg=16,rings=9)
    # Separate brow, recessed smoked visor and cheek plates; no oversized cartoon eyes.
    for sign in (-1,1):
        if precision:plate(head,(sign*.081,.116,1.635),(.058,.05,.105),steel,'head',rot=(0,sign*.2,0))
        else:sphere(head,(sign*.081,.105,1.635),(.039,.028,.064),steel,'head',seg=12,rings=7,rot=(0,sign*.2,0))
        limb(head,(sign*.093,.101,1.73),(sign*.018,.137,1.725),.009,.006,gold,'head')
        for j in range(3):
            limb(head,(sign*.022,.13,1.63+j*.012),(sign*.061,.123,1.64+j*.012),.002,.002,gold,'head',seg=6)
    if precision:
        plate(head,(0,.13,1.698),(.172*head_factor,.025,.05),mats.get('visor',cloth),'head')
        plate(head,(0,.145,1.707),(.123,.003,.004),glass,'head')
    else:sphere(head,(0,.129,1.698),(.083*head_factor,.016,.027),mats.get('visor',cloth),'head',seg=16,rings=7)
    # A closed visor surround, temple vents and a raised central helmet seam.
    for sign in (-1,1):
        limb(head,(sign*.084,.133,1.677),(sign*.075,.132,1.723),.004,.004,leather,'head',seg=8)
        limb(head,(sign*.075,.132,1.723),(0,.146,1.73),.004,.004,gold,'head',seg=8)
        for vent in range(3):
            limb(head,(sign*.11,.05-vent*.014,1.69),(sign*.112,.05-vent*.014,1.714),.002,.002,leather,'head',seg=6)
    limb(head,(0,.015,1.817),(0,.106,1.774),.004,.004,gold,'head',seg=8)
    limb(head,(0,0,1.47),(0,0,1.56),.057,.052,mats.get('skin',leather),'neck',seg=14)
    hood=parts['slot_hair']
    sphere(hood,(0,-.065,1.62),(.103,.072,.12),cloth,'head',seg=14,rings=8)

    torso=parts['slot_torso']
    sphere(torso,(0,0,1.48),(.074,.075,.022),mats.get('shirt',cloth),'neck',seg=12,rings=6)
    # Closed cross-section loft: broad chest, tapered waist, modeled abdomen lames.
    sections=[(1.04,.15,.095),(1.13,.16,.105),(1.26,.19,.12),(1.36,.205,.124),(1.44,.16,.09)]
    for j in range(len(sections)-1):
        for i in range(24):
            points=[];weights=[]
            for row,col in [(j,i),(j,(i+1)%24),(j+1,(i+1)%24),(j+1,i)]:
                z,rx,ry=sections[row]; a=col*math.tau/24
                points.append((rx*math.cos(a),ry*math.sin(a),z))
                weights.append({bone('spine' if row<2 else 'chest'):1})
            torso.poly(points,weights,steel,smooth=True)
    for j in range(4):
        if precision:
            plate(torso,(0,.12,1.09+j*.035),(.27,.013,.018),steel,'spine',rim=gold)
        else:torso.limb((-.145,.111,1.09+j*.035),(.145,.111,1.09+j*.035),.006,.006,gold,bone('spine'),seg=10)
        for sign in (-1,1): stud(torso,(sign*.13,.12,1.09+j*.035),'spine',.004)
    for sign in (-1,1):
        limb(torso,(sign*.025,.126,1.37),(sign*.166,.103,1.32),.006,.003,gold,'chest',seg=10)
        limb(torso,(sign*.025,.127,1.365),(sign*.14,.12,1.25),.003,.002,gold,'chest',seg=8)
        if precision:
            plate(torso,(sign*.092,.126,1.32),(.125,.028,.145),steel,'chest')
            plate(torso,(sign*.092,.142,1.342),(.065,.004,.006),glass,'chest')
    for sign,side in [(-1,'l'),(1,'r')]:
        shoulder=(sign*.205,0,1.405); elbow=(sign*.36,0,1.18); wrist=(sign*.52,0,.97)
        if precision:
            plate(torso,shoulder,(.19,.19,.135),steel,'shoulder_'+side,rim=gold,rot=(0,-sign*.16,0))
            plate(torso,(sign*.205,.098,1.405),(.09,.005,.009),glass,'shoulder_'+side)
        else:
            sphere(torso,shoulder,(.105,.115,.076),steel,'shoulder_'+side,seg=16,rings=9)
            sphere(torso,(sign*.218,0,1.385),(.107,.12,.029),gold,'shoulder_'+side,seg=14,rings=7)
        limb(torso,(sign*.21,0,1.37),elbow,.061,.047,cloth,'upperarm_'+side)
        sphere(torso,elbow,(.058,.055,.06),gold,'lowerarm_'+side,seg=12,rings=7)
        if precision:
            sleeve(torso,elbow,wrist,.061,steel,bone('lowerarm_'+side))
            at=tuple(elbow[i]*.4+wrist[i]*.6 for i in range(3))
            plate(torso,(at[0],.055,at[2]),(.078,.015,.15),steel,'lowerarm_'+side,rim=gold,rot=(0,-sign*.6,0))
            plate(torso,(at[0],.064,at[2]),(.007,.003,.105),glass,'lowerarm_'+side,rot=(0,-sign*.6,0))
        else:limb(torso,elbow,wrist,.057,.039,steel,'lowerarm_'+side,seg=14)
        for layer in range(0 if precision else 3):
            t=(layer+1)/5
            at=tuple(elbow[i]*(1-t)+wrist[i]*t for i in range(3))
            sphere(torso,(at[0],at[1]+.035,at[2]),(.047,.03,.043),steel,'lowerarm_'+side,seg=12,rings=7)
            stud(torso,(at[0],at[1]+.064,at[2]),'lowerarm_'+side,.003)
        # A palm plus five independent fingers with bent phalanges.
        sphere(torso,(sign*.552,0,.935),(.038,.028,.055),leather,'hand_'+side,seg=12,rings=7)
        for finger in range(4):
            y=(finger-1.5)*.017; length=[.049,.062,.058,.044][finger]
            a=(sign*.562,y,.91); b=(sign*.575,y,.91-length*.55); c=(sign*.565,y+.006,.91-length)
            limb(torso,a,b,.008,.007,leather,'hand_'+side,seg=6)
            limb(torso,b,c,.007,.0055,leather,'hand_'+side,seg=6)
            stud(torso,(sign*.559,y,.927),'hand_'+side,.004)
        limb(torso,(sign*.532,.026,.952),(sign*.54,.052,.925),.012,.009,leather,'hand_'+side,seg=8)
        for j in range(5): stud(torso,(sign*(.216+j*.012),.078,1.425-j*.004),'shoulder_'+side)

    legs=parts['slot_legs']
    sphere(legs,(0,0,.975),(.16,.103,.1),cloth,'pelvis',seg=14,rings=8)
    for sign,side in [(-1,'l'),(1,'r')]:
        limb(legs,(sign*.10,0,.98),(sign*.10,0,.53),.087,.058,cloth,'thigh_'+side,seg=14)
        if precision:plate(legs,(sign*.10,.047,.53),(.115,.075,.135),steel,'calf_'+side,rim=gold)
        else:sphere(legs,(sign*.10,.046,.53),(.066,.046,.075),steel,'calf_'+side,seg=12,rings=8)
        for level in range(2):
            if precision:plate(legs,(sign*.10,.045,.59+level*.095),(.13,.04,.065),steel,'thigh_'+side)
            else:sphere(legs,(sign*.10,.045,.59+level*.095),(.075,.023,.043),steel,'thigh_'+side,seg=12,rings=7)
            for offset in [-1,1]:stud(legs,(sign*.10+offset*.055,.067,.59+level*.095),'thigh_'+side,.004)
        limb(legs,(sign*.10,0,.49),(sign*.10,0,.14),.058,.042,leather,'calf_'+side,seg=14)
        if precision:
            plate(legs,(sign*.10,.052,.32),(.095,.032,.29),steel,'calf_'+side)
            plate(legs,(sign*.10,.07,.33),(.006,.003,.18),glass,'calf_'+side)
        for j in range(0 if precision else 3):
            sphere(legs,(sign*.10,.036,.23+j*.068),(.051,.028,.045),steel,'calf_'+side,seg=10,rings=6)
    boots=parts['slot_boots']
    for sign,side in [(-1,'l'),(1,'r')]:
        limb(boots,(sign*.10,0,.24),(sign*.10,0,.08),.054,.055,mats.get('boots',leather),'calf_'+side)
        sphere(boots,(sign*.10,.055,.062),(.058,.133,.053),mats.get('boots',leather),'foot_'+side,seg=16,rings=8)
        if precision:plate(boots,(sign*.10,.151,.064),(.105,.034,.05),steel,'foot_'+side)
        else:sphere(boots,(sign*.10,.139,.064),(.059,.055,.033),steel,'foot_'+side,seg=14,rings=7)
        for j in range(8):
            boots.box((sign*.10,-.055+j*.028,.014),(.109,.017,.018),leather,bone('foot_'+side))
        for j in range(4):
            limb(boots,(sign*.10-.032,.014+j*.023,.11),(sign*.10+.032,.014+j*.023,.11),.0025,.0025,gold,'foot_'+side,seg=6)
    acc=parts['slot_accessory']
    # A shaped belt, forged buckle and edge stitching add silhouette-level detail.
    for j in range(24):
        a=j*math.tau/24; b=(j+1)*math.tau/24
        limb(acc,(.158*math.cos(a),.104*math.sin(a),1.025),(.158*math.cos(b),.104*math.sin(b),1.025),.009,.009,leather,'pelvis',seg=8)
    acc.box((0,.114,1.025),(.052,.016,.052),gold,bone('pelvis'))
    acc.box((0,.126,1.025),(.029,.009,.03),steel,bone('pelvis'))
    for sign in (-1,1):
        acc.box((sign*.134,-.094,1.01),(.105,.07,.16),leather,bone('pelvis'),rot=(0,sign*.1,0))
        acc.box((sign*.134,-.132,1.045),(.035,.012,.033),gold,bone('pelvis'))
    # Double-sided, folded fabric mantle, attached to the cape joint where available.
    cape_bone=bones.get('cape',bone('chest'))
    for row in range(12):
        for col in range(12):
            pts=[]
            for r,c in [(row,col),(row+1,col),(row+1,col+1),(row,col+1)]:
                t=r/12; u=c/12*2-1
                pts.append((u*(.16+t*.12),-.13-t*.055-.018*math.cos(u*math.pi*4),1.43-t*.62))
            acc.poly(pts,[{cape_bone:1}]*4,mats.get('cape',cloth),smooth=True)
    for sign in (-1,1):
        for row in range(12):
            def cape_edge(t):
                return (sign*(.16+t*.12),-.13-t*.055-.018,1.43-t*.62)
            acc.limb(cape_edge(row/12),cape_edge((row+1)/12),.0035,.0035,gold,cape_bone,seg=6)
    aura=parts['slot_aura']
    if precision:
        plate(aura,(0,.137,1.32),(.052,.024,.072),gold,'chest')
        plate(aura,(0,.151,1.32),(.031,.005,.047),glass,'chest')
    else:
        sphere(aura,(0,.135,1.32),(.031,.014,.043),gold,'chest',seg=14,rings=8)
        sphere(aura,(0,.148,1.32),(.019,.007,.029),glass,'chest',seg=12,rings=7)
    return list(parts.values())

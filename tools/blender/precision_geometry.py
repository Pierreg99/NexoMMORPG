"""Closed chamfered armor geometry in source metres, using existing rig joints."""
import math
from mathutils import Euler, Vector


def panel(part, center, size, material, bone, rim=None, rot=(0,0,0)):
    """Eight-cut plate with true bevel faces; local +Y is its front surface."""
    width,depth,height=size
    cut=.18
    outline=[(-1+cut,-1),(1-cut,-1),(1,-1+cut),(1,1-cut),
             (1-cut,1),(-1+cut,1),(-1,1-cut),(-1,-1+cut)]
    bevel=min(width,height,depth)*.22
    rotation=Euler(rot).to_matrix();origin=Vector(center)
    def transform(x,y,z):return tuple(origin+rotation@Vector((x,y,z)))
    rings=[]
    for y,inset in [(-depth/2,0),(depth/2-bevel,0),(depth/2,bevel)]:
        rings.append([transform(x*(width/2-inset),y,z*(height/2-inset)) for x,z in outline])
    for layer in range(2):
        for i in range(8):
            j=(i+1)%8
            part.poly([rings[layer][i],rings[layer][j],rings[layer+1][j],rings[layer+1][i]],
                      [{bone:1}]*4,rim if layer==1 and rim else material)
    part.poly(list(reversed(rings[0])),[{bone:1}]*8,material)
    part.poly(rings[-1],[{bone:1}]*8,material)


def sleeve(part,start,end,radius,material,bone):
    """Faceted closed gauntlet with a tapered wrist and modeled cuff break."""
    a,b=Vector(start),Vector(end);axis=(b-a).normalized()
    front=Vector((0,1,0));side=axis.cross(front).normalized()
    outline=[(-.72,-1),(.72,-1),(1,-.72),(1,.72),(.72,1),(-.72,1),(-1,.72),(-1,-.72)]
    rings=[]
    for t,r in [(0,.86),(.15,1),(.78,.83),(1,.64)]:
        center=a.lerp(b,t)
        rings.append([tuple(center+(side*x+front*y)*radius*r) for x,y in outline])
    for row in range(len(rings)-1):
        for i in range(8):
            j=(i+1)%8
            part.poly([rings[row][i],rings[row][j],rings[row+1][j],rings[row+1][i]],[{bone:1}]*4,material)
    part.poly(list(reversed(rings[0])),[{bone:1}]*8,material)
    part.poly(rings[-1],[{bone:1}]*8,material)

"""Small baked engineering surfaces; ordinary glTF PBR rather than runtime effects."""
import math
import os
import bpy

ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'../..'))


def tile(kind,channel):
    import numpy as np
    name='nexo-overdrive-v1-'+kind+'-'+channel
    existing=bpy.data.images.get(name)
    if existing:return existing
    folder=os.path.join(ROOT,'build/physical-textures');os.makedirs(folder,exist_ok=True)
    path=os.path.join(folder,name+'.png')
    if not os.path.exists(path):
        y,x=np.mgrid[0:256,0:256].astype(np.float32)/256
        if kind=='weave':
            pattern=np.sin(x*math.tau*64)*np.sin(y*math.tau*64)
            height=pattern*.025
            rough=.74+pattern*.065
        else:
            pattern=np.sin(x*math.tau*113+.2*np.sin(y*math.tau*3))
            height=pattern*.012
            rough=.30+pattern*.035+.03*np.cos(y*math.tau*5)
        pixels=np.ones((256,256,4),dtype=np.float32)
        if channel=='normal':
            dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*2
            dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*2
            normals=np.stack((-dx,-dy,np.ones_like(dx)),axis=2)
            normals/=np.linalg.norm(normals,axis=2,keepdims=True)
            pixels[:,:,:3]=normals*.5+.5
        else:pixels[:,:,:3]=(np.round(rough*127)/127)[:,:,None]
        image=bpy.data.images.new(name,width=256,height=256)
        image.colorspace_settings.name='Non-Color';image.pixels.foreach_set(pixels.ravel())
        image.filepath_raw=path;image.file_format='PNG';image.save();bpy.data.images.remove(image)
    image=bpy.data.images.load(path,check_existing=False);image.name=name
    image.colorspace_settings.name='Non-Color'
    return image


def apply(material,name):
    bsdf=material.node_tree.nodes.get('Principled BSDF')
    if name=='cyan glass':
        bsdf.inputs['Transmission Weight'].default_value=.15
        bsdf.inputs['IOR'].default_value=1.46
        bsdf.inputs['Roughness'].default_value=.18
        bsdf.inputs['Emission Color'].default_value=bsdf.inputs['Base Color'].default_value
        bsdf.inputs['Emission Strength'].default_value=.35
        return True
    if name not in ('steel armor','gold trim','navy fabric'):return False
    kind='weave' if name=='navy fabric' else 'alloy'
    bsdf.inputs['Metallic'].default_value=0 if kind=='weave' else .84
    nodes,links=material.node_tree.nodes,material.node_tree.links
    for channel,input_name in [('normal','Normal'),('roughness','Roughness')]:
        texture=nodes.new('ShaderNodeTexImage');texture.image=tile(kind,channel)
        if channel=='normal':
            normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.35
            links.new(texture.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],bsdf.inputs[input_name])
        else:links.new(texture.outputs['Color'],bsdf.inputs[input_name])
    material['nexoSurfaceProfile']='precision-overdrive-v1'
    return True

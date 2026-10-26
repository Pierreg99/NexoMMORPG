"""Run with UnrealEditor-Cmd -run=pythonscript -script=<this file>.

Imports prepared FBX/texture sources, builds real material assets, and saves 12 maps.
Requires the project's native Editor target to have been compiled first.
"""
import json
import re
from pathlib import Path
import unreal

PROJECT=Path(unreal.Paths.project_dir())
SOURCE=PROJECT/'SourceAssets'
DATA=PROJECT/'Content/Data'
TOOLS=unreal.AssetToolsHelpers.get_asset_tools()
LIB=unreal.EditorAssetLibrary
MAT=unreal.MaterialEditingLibrary
REPORT={'status':'running','models':[],'maps':[],'warnings':[],
    'scope':'FBX/texture/material import and map package creation; no gameplay, rendering or networking acceptance',
    'materialApproximation':'glTF transmission is represented by a translucent material; exact volume/refraction parity requires visual acceptance'}

def name(value):return re.sub(r'[^a-zA-Z0-9_]','_',value)
def mkdir(path):LIB.make_directory(path)
def load(path):return unreal.load_asset(path) if LIB.does_asset_exist(path) else None
def save(asset):LIB.save_loaded_asset(asset)
def asset(asset_name,path,cls,factory):
    existing=load(path+'/'+asset_name)
    return existing or TOOLS.create_asset(asset_name,path,cls,factory)

def expression(material,cls,param=None,x=0,y=0):
    node=MAT.create_material_expression(material,cls,x,y)
    if param is not None:node.set_editor_property('parameter_name',param)
    if node is None:raise RuntimeError('Could not create material expression '+str(cls))
    return node

def link(a,out,b,slot):
    if not MAT.connect_material_expressions(a,out,b,slot):raise RuntimeError('Material connection failed: '+slot)

def master_material(asset_name,glow=False,glass=False):
    existing=load('/Game/Nexo/Materials/'+asset_name)
    if existing:return existing
    m=asset(asset_name,'/Game/Nexo/Materials',unreal.Material,unreal.MaterialFactoryNew())
    m.set_editor_property('two_sided',True)
    if glow:
        m.set_editor_property('shading_model',unreal.MaterialShadingModel.MSM_UNLIT)
        m.set_editor_property('blend_mode',unreal.BlendMode.BLEND_ADDITIVE)
    if glass:
        m.set_editor_property('blend_mode',unreal.BlendMode.BLEND_TRANSLUCENT)
        opacity=expression(m,unreal.MaterialExpressionScalarParameter,'Opacity',0,600)
        opacity.set_editor_property('default_value',.22)
        MAT.connect_material_property(opacity,'',unreal.MaterialProperty.MP_OPACITY)
    base=expression(m,unreal.MaterialExpressionVectorParameter,'BaseColor',-600,0)
    base.set_editor_property('default_value',unreal.LinearColor(.4,.4,.4,1))
    emission=expression(m,unreal.MaterialExpressionVectorParameter,'EmissiveColor',-600,600)
    emission.set_editor_property('default_value',unreal.LinearColor(0,0,0,1))
    MAT.connect_material_property(emission,'',unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    if not glow:
        sample=expression(m,unreal.MaterialExpressionTextureSampleParameter2D,'BaseMap',-600,-200)
        sample.set_editor_property('texture',texture('Defaults/White.png','color'))
        sample.set_editor_property('sampler_type',unreal.MaterialSamplerType.SAMPLERTYPE_COLOR)
        uv=expression(m,unreal.MaterialExpressionTextureCoordinate,x=-1200,y=-200)
        tiling=expression(m,unreal.MaterialExpressionScalarParameter,'UVScale',-1200,-400)
        tiling.set_editor_property('default_value',1.)
        uv_mul=expression(m,unreal.MaterialExpressionMultiply,x=-900,y=-200)
        link(uv,'',uv_mul,'A');link(tiling,'',uv_mul,'B');link(uv_mul,'',sample,'UVs')
        product=expression(m,unreal.MaterialExpressionMultiply,x=-250,y=0)
        link(base,'',product,'A');link(sample,'RGB',product,'B')
        MAT.connect_material_property(product,'',unreal.MaterialProperty.MP_BASE_COLOR)
        normal=expression(m,unreal.MaterialExpressionTextureSampleParameter2D,'NormalMap',-600,200)
        normal.set_editor_property('texture',texture('Defaults/Normal.png','normal'))
        normal.set_editor_property('sampler_type',unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL)
        link(uv_mul,'',normal,'UVs')
        normal_scale=expression(m,unreal.MaterialExpressionVectorParameter,'NormalScale',-600,300)
        normal_scale.set_editor_property('default_value',unreal.LinearColor(1,1,1,1))
        normal_mul=expression(m,unreal.MaterialExpressionMultiply,x=-250,y=200)
        normal_unit=expression(m,unreal.MaterialExpressionNormalize,x=0,y=200)
        link(normal,'RGB',normal_mul,'A');link(normal_scale,'',normal_mul,'B');link(normal_mul,'',normal_unit,'VectorInput')
        MAT.connect_material_property(normal_unit,'',unreal.MaterialProperty.MP_NORMAL)
        orm=expression(m,unreal.MaterialExpressionTextureSampleParameter2D,'ORMMap',-600,400)
        orm.set_editor_property('texture',texture('Defaults/White.png','orm'))
        orm.set_editor_property('sampler_type',unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
        link(uv_mul,'',orm,'UVs')
        for parameter,channel,prop,default in [('Roughness','G',unreal.MaterialProperty.MP_ROUGHNESS,.8),('Metallic','B',unreal.MaterialProperty.MP_METALLIC,0.)]:
            factor=expression(m,unreal.MaterialExpressionScalarParameter,parameter,-250,400)
            factor.set_editor_property('default_value',default)
            multiply=expression(m,unreal.MaterialExpressionMultiply,x=0,y=400)
            link(orm,channel,multiply,'A');link(factor,'',multiply,'B');MAT.connect_material_property(multiply,'',prop)
    MAT.recompile_material(m);save(m);return m

TEXTURES={}
def texture(relative,kind='color'):
    if not relative:return None
    key=(relative,kind)
    if key in TEXTURES:return TEXTURES[key]
    p=SOURCE/relative
    if not p.is_file():raise RuntimeError('Missing prepared texture '+str(p))
    target='T_'+name(p.stem)+'_'+kind
    path='/Game/Nexo/Textures/'+target
    result=load(path)
    if result is None:
        task=unreal.AssetImportTask();task.set_editor_property('filename',str(p));task.set_editor_property('destination_path','/Game/Nexo/Textures')
        task.set_editor_property('destination_name',target);task.set_editor_property('automated',True);task.set_editor_property('replace_existing',True);task.set_editor_property('save',True)
        TOOLS.import_asset_tasks([task])
        imported=task.get_editor_property('imported_object_paths')
        if not imported:raise RuntimeError('Texture import failed '+relative)
        result=load(imported[0])
    result.set_editor_property('srgb',kind=='color')
    if kind=='normal':result.set_editor_property('compression_settings',unreal.TextureCompressionSettings.TC_NORMALMAP)
    elif kind=='orm':result.set_editor_property('compression_settings',unreal.TextureCompressionSettings.TC_MASKS)
    if kind=='normal':result.set_editor_property('flip_green_channel',True) # glTF/OpenGL -> UE/DirectX tangent convention
    save(result);TEXTURES[key]=result;return result

def instance(asset_name,parent,path='/Game/Nexo/Materials'):
    result=asset(asset_name,path,unreal.MaterialInstanceConstant,unreal.MaterialInstanceConstantFactoryNew())
    MAT.set_material_instance_parent(result,parent);return result

def vector(instance,key,values):
    MAT.set_material_instance_vector_parameter_value(instance,key,unreal.LinearColor(*values[:3],1.))
def scalar(instance,key,value):MAT.set_material_instance_scalar_parameter_value(instance,key,float(value))

def model_material(record):
    m=instance(record['asset'],GLASS if record['glass'] else PBR)
    vector(m,'BaseColor',record['baseColor']);vector(m,'EmissiveColor',record['emissive'])
    scalar(m,'Metallic',record['metallic']);scalar(m,'Roughness',record['roughness'])
    normal_scale=record.get('normalScale',1.)
    vector(m,'NormalScale',[normal_scale,normal_scale,1])
    if record['glass']:scalar(m,'Opacity',max(.05,1.-record.get('transmission',.78)))
    for param,field,kind in [('BaseMap','baseMap','color'),('NormalMap','normalMap','normal'),('ORMMap','ormMap','orm')]:
        if record[field]:MAT.set_material_instance_texture_parameter_value(m,param,texture(record[field],kind))
    save(m);return m

def fbx_import(file,package,asset_name,options):
    task=unreal.AssetImportTask();task.set_editor_property('filename',str(SOURCE/file))
    task.set_editor_property('destination_path',package);task.set_editor_property('destination_name',asset_name)
    task.set_editor_property('automated',True);task.set_editor_property('replace_existing',True);task.set_editor_property('save',True);task.set_editor_property('options',options)
    # The authored options below are legacy FBX settings. Explicitly select
    # that factory instead of silently switching to an Interchange pipeline.
    task.set_editor_property('factory',unreal.FbxFactory())
    TOOLS.import_asset_tasks([task])
    imported=task.get_editor_property('imported_object_paths')
    result=load(package+'/'+asset_name)
    if not imported or result is None:raise RuntimeError('FBX import did not produce '+package+'/'+asset_name)
    return result

def import_model(config):
    prepared=SOURCE/config['name']/'asset.json'
    if not prepared.is_file():raise RuntimeError('Run prepare_assets.py for every model first: '+str(prepared))
    m=json.loads(prepared.read_text())
    if m['sourceSha256']!=config['sha256']:raise RuntimeError('Stale prepared FBX source: '+m['id'])
    options=unreal.FbxImportUI()
    options.set_editor_property('automated_import_should_detect_type',False)
    options.set_editor_property('import_as_skeletal',m['skeletal']);options.set_editor_property('import_mesh',True)
    options.set_editor_property('import_animations',False);options.set_editor_property('import_materials',False);options.set_editor_property('import_textures',False)
    options.set_editor_property('override_full_name',True)
    options.set_editor_property('mesh_type_to_import',unreal.FBXImportType.FBXIT_SKELETAL_MESH if m['skeletal'] else unreal.FBXImportType.FBXIT_STATIC_MESH)
    data=options.skeletal_mesh_import_data if m['skeletal'] else options.static_mesh_import_data
    data.set_editor_property('convert_scene',True);data.set_editor_property('convert_scene_unit',True)
    data.set_editor_property('force_front_x_axis',True)
    data.set_editor_property('normal_import_method',unreal.FBXNormalImportMethod.FBXNIM_IMPORT_NORMALS_AND_TANGENTS)
    if not m['skeletal']:
        data.set_editor_property('combine_meshes',True)
        data.set_editor_property('auto_generate_collision',False)
    mesh=fbx_import(m['mesh'],m['package'],m['asset'],options)
    materials={name(item['name']).casefold():model_material(item) for item in m['materials']}
    slots=mesh.get_editor_property('materials' if m['skeletal'] else 'static_materials')
    if not slots:raise RuntimeError('Imported mesh has no material slots '+m['id'])
    for i,slot in enumerate(slots):
        key=name(str(slot.get_editor_property('material_slot_name'))).casefold()
        match=materials.get(key)
        if match is None:raise RuntimeError('Unmatched material slot '+key+' on '+m['id'])
        slot.set_editor_property('material_interface',match)
    mesh.set_editor_property('materials' if m['skeletal'] else 'static_materials',slots);save(mesh)
    if m['skeletal']:
        skeleton=mesh.get_editor_property('skeleton')
        for clip,path in m['animations'].items():
            opts=unreal.FbxImportUI();opts.set_editor_property('automated_import_should_detect_type',False)
            opts.set_editor_property('mesh_type_to_import',unreal.FBXImportType.FBXIT_ANIMATION)
            opts.set_editor_property('import_as_skeletal',True);opts.set_editor_property('import_mesh',False)
            opts.set_editor_property('import_animations',True);opts.set_editor_property('skeleton',skeleton)
            opts.set_editor_property('override_animation_name','A_'+m['name']+'_'+name(clip))
            opts.set_editor_property('import_materials',False);opts.set_editor_property('import_textures',False)
            opts.anim_sequence_import_data.set_editor_property('convert_scene',True)
            opts.anim_sequence_import_data.set_editor_property('convert_scene_unit',True)
            opts.anim_sequence_import_data.set_editor_property('force_front_x_axis',True)
            opts.anim_sequence_import_data.set_editor_property('animation_length',unreal.FBXAnimationLengthImportType.FBXALIT_EXPORTED_TIME)
            opts.anim_sequence_import_data.set_editor_property('use_default_sample_rate',True)
            fbx_import(path,m['package'],'A_'+m['name']+'_'+name(clip),opts)
    REPORT['models'].append({'id':m['id'],'clips':len(m['animations']),'asset':mesh.get_path_name()})
    unreal.log('[nexo-unreal] Imported '+m['id'])

def landscapes():
    for ground in ['metal_plate','denim_fabric','brown_leather','snow_02','coast_sand_01','dark_rock_02','brown_mud_02']:
        m=instance('MI_Ground_'+ground,PBR)
        for param,channel,kind in [('BaseMap','diff','color'),('NormalMap','nor_gl','normal'),('ORMMap','rough','orm')]:
            MAT.set_material_instance_texture_parameter_value(m,param,texture('Landscape/'+ground+'_'+channel+'.jpg',kind))
        vector(m,'BaseColor',[1,1,1]);scalar(m,'Metallic',0);scalar(m,'Roughness',.9);scalar(m,'UVScale',1);save(m)
        # Layered variant used by ANexoWorldDirector when present; the plain MI_Ground stays as fallback.
        t=instance('MI_Terrain_'+ground,TERRAIN)
        for param,channel,kind in [('BaseMap','diff','color'),('NormalMap','nor_gl','normal'),('ORMMap','rough','orm')]:
            MAT.set_material_instance_texture_parameter_value(t,param,texture('Landscape/'+ground+'_'+channel+'.jpg',kind))
        MAT.set_material_instance_texture_parameter_value(t,'RockMap',texture('Landscape/dark_rock_02_diff.jpg','color'));scalar(t,'UVScale',1);save(t)
    bark=instance('MI_Bark',PBR)
    for param,file,kind in [('BaseMap','bark-color.jpg','color'),('NormalMap','bark-normal.jpg','normal'),('ORMMap','bark-roughness.jpg','orm')]:
        MAT.set_material_instance_texture_parameter_value(bark,param,texture('Landscape/'+file,kind))
    vector(bark,'BaseColor',[1,1,1]);scalar(bark,'Metallic',0);scalar(bark,'Roughness',.95);save(bark)
    if load('/Game/Nexo/Materials/M_NexoFoliage') is None:
        foliage=asset('M_NexoFoliage','/Game/Nexo/Materials',unreal.Material,unreal.MaterialFactoryNew())
        foliage.set_editor_property('two_sided',True);foliage.set_editor_property('blend_mode',unreal.BlendMode.BLEND_MASKED)
        foliage.set_editor_property('shading_model',unreal.MaterialShadingModel.MSM_TWOSIDED_FOLIAGE)
        foliage.set_editor_property('opacity_mask_clip_value',.45)
        uv=expression(foliage,unreal.MaterialExpressionTextureCoordinate,x=-900,y=0)
        # Crop the same needle-bearing area as the tested browser tree cards.
        crop=expression(foliage,unreal.MaterialExpressionConstant2Vector,x=-900,y=150)
        crop.set_editor_property('r',.39);crop.set_editor_property('g',.38)
        shift=expression(foliage,unreal.MaterialExpressionConstant2Vector,x=-900,y=300)
        shift.set_editor_property('r',.27);shift.set_editor_property('g',.22)
        multiply=expression(foliage,unreal.MaterialExpressionMultiply,x=-650,y=0)
        offset=expression(foliage,unreal.MaterialExpressionAdd,x=-400,y=0)
        link(uv,'',multiply,'A');link(crop,'',multiply,'B');link(multiply,'',offset,'A');link(shift,'',offset,'B')
        for file,kind,prop,output in [('fir-needles-color.jpg','color',unreal.MaterialProperty.MP_BASE_COLOR,'RGB'),('fir-needles-alpha.jpg','orm',unreal.MaterialProperty.MP_OPACITY_MASK,'R')]:
            sample=expression(foliage,unreal.MaterialExpressionTextureSample,x=-150,y=0)
            sample.set_editor_property('texture',texture('Landscape/'+file,kind))
            sample.set_editor_property('sampler_type',unreal.MaterialSamplerType.SAMPLERTYPE_COLOR if kind=='color' else unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)
            link(offset,'',sample,'UVs');MAT.connect_material_property(sample,output,prop)
            if kind=='color':MAT.connect_material_property(sample,'RGB',unreal.MaterialProperty.MP_SUBSURFACE_COLOR)
        MAT.recompile_material(foliage);save(foliage)

def terrain_material():
    """Layered ground master driven by the terrain vertex colors from NexoRules::Layers:
    R exposed rock (RockMap * RockTint), G damp shoreline (darker, smoother), B patch-tint mask (PatchTint * PatchAmount)."""
    existing=load('/Game/Nexo/Materials/M_NexoTerrain')
    if existing:return existing
    m=asset('M_NexoTerrain','/Game/Nexo/Materials',unreal.Material,unreal.MaterialFactoryNew())
    uv=expression(m,unreal.MaterialExpressionTextureCoordinate,x=-1600,y=0)
    tiling=expression(m,unreal.MaterialExpressionScalarParameter,'UVScale',-1600,150);tiling.set_editor_property('default_value',1.)
    tiled=expression(m,unreal.MaterialExpressionMultiply,x=-1400,y=0);link(uv,'',tiled,'A');link(tiling,'',tiled,'B')
    samples={}
    for param,y,kind,sampler in [('BaseMap',-300,'color',unreal.MaterialSamplerType.SAMPLERTYPE_COLOR),('RockMap',0,'color',unreal.MaterialSamplerType.SAMPLERTYPE_COLOR),
                                 ('NormalMap',300,'normal',unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL),('ORMMap',600,'orm',unreal.MaterialSamplerType.SAMPLERTYPE_MASKS)]:
        node=expression(m,unreal.MaterialExpressionTextureSampleParameter2D,param,-1150,y)
        node.set_editor_property('texture',texture('Landscape/dark_rock_02_'+{'color':'diff','normal':'nor_gl','orm':'rough'}[kind]+'.jpg',kind))
        node.set_editor_property('sampler_type',sampler)
        link(tiled,'',node,'UVs');samples[param]=node
    weights=expression(m,unreal.MaterialExpressionVertexColor,x=-1150,y=900)
    patch_tint=expression(m,unreal.MaterialExpressionVectorParameter,'PatchTint',-900,-500);patch_tint.set_editor_property('default_value',unreal.LinearColor(1,1,1,1))
    patch_amount=expression(m,unreal.MaterialExpressionScalarParameter,'PatchAmount',-900,-380)
    rock_tint=expression(m,unreal.MaterialExpressionVectorParameter,'RockTint',-900,100);rock_tint.set_editor_property('default_value',unreal.LinearColor(.82,.8,.78,1))
    strong=expression(m,unreal.MaterialExpressionMultiply,x=-700,y=-500);strong.set_editor_property('const_b',1.7);link(patch_tint,'',strong,'A')
    mask=expression(m,unreal.MaterialExpressionMultiply,x=-700,y=-380);link(weights,'B',mask,'A');link(patch_amount,'',mask,'B')
    factor=expression(m,unreal.MaterialExpressionLinearInterpolate,x=-500,y=-450);factor.set_editor_property('const_a',1.)
    link(strong,'',factor,'B');link(mask,'',factor,'Alpha')
    tinted=expression(m,unreal.MaterialExpressionMultiply,x=-300,y=-300);link(samples['BaseMap'],'RGB',tinted,'A');link(factor,'',tinted,'B')
    rocky=expression(m,unreal.MaterialExpressionMultiply,x=-300,y=0);link(samples['RockMap'],'RGB',rocky,'A');link(rock_tint,'',rocky,'B')
    layered=expression(m,unreal.MaterialExpressionLinearInterpolate,x=-100,y=-150);link(tinted,'',layered,'A');link(rocky,'',layered,'B');link(weights,'R',layered,'Alpha')
    damp=expression(m,unreal.MaterialExpressionMultiply,x=-300,y=900);damp.set_editor_property('const_b',.32);link(weights,'G',damp,'A')
    dry=expression(m,unreal.MaterialExpressionOneMinus,x=-100,y=900);link(damp,'',dry,'')
    color=expression(m,unreal.MaterialExpressionMultiply,x=100,y=0);link(layered,'',color,'A');link(dry,'',color,'B')
    MAT.connect_material_property(color,'',unreal.MaterialProperty.MP_BASE_COLOR)
    MAT.connect_material_property(samples['NormalMap'],'RGB',unreal.MaterialProperty.MP_NORMAL)
    gloss=expression(m,unreal.MaterialExpressionMultiply,x=-300,y=1050);gloss.set_editor_property('const_b',.8);link(weights,'G',gloss,'A')
    rough=expression(m,unreal.MaterialExpressionLinearInterpolate,x=100,y=600);rough.set_editor_property('const_b',.42)
    link(samples['ORMMap'],'R',rough,'A');link(gloss,'',rough,'Alpha')
    MAT.connect_material_property(rough,'',unreal.MaterialProperty.MP_ROUGHNESS)
    MAT.recompile_material(m);save(m)
    return m

def flora_material():
    """Vertex-colored flora master for the runtime Worldscale meshes (NexoFlora.h).

    Parameters set per role by ANexoWorldDirector: Tint, EmissiveColor, Roughness, Sway and SwayHeight
    (centimetres) and MotionEnabled (0 freezes the wind for reduced motion)."""
    if load('/Game/Nexo/Materials/M_NexoFlora'):return
    m=asset('M_NexoFlora','/Game/Nexo/Materials',unreal.Material,unreal.MaterialFactoryNew())
    m.set_editor_property('two_sided',True)
    m.set_editor_property('used_with_instanced_static_meshes',True)
    color=expression(m,unreal.MaterialExpressionVertexColor,x=-900,y=0)
    tint=expression(m,unreal.MaterialExpressionVectorParameter,'Tint',-900,150)
    tint.set_editor_property('default_value',unreal.LinearColor(1,1,1,1))
    base=expression(m,unreal.MaterialExpressionMultiply,x=-600,y=0)
    link(color,'',base,'A');link(tint,'',base,'B')
    MAT.connect_material_property(base,'',unreal.MaterialProperty.MP_BASE_COLOR)
    rough=expression(m,unreal.MaterialExpressionScalarParameter,'Roughness',-600,200)
    rough.set_editor_property('default_value',.82)
    MAT.connect_material_property(rough,'',unreal.MaterialProperty.MP_ROUGHNESS)
    emission=expression(m,unreal.MaterialExpressionVectorParameter,'EmissiveColor',-600,300)
    emission.set_editor_property('default_value',unreal.LinearColor(0,0,0,1))
    MAT.connect_material_property(emission,'',unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    # Wind: offset grows with (height above the instance pivot / SwayHeight)^2, phased by pivot position.
    world=expression(m,unreal.MaterialExpressionWorldPosition,x=-1800,y=600)
    pivot=expression(m,unreal.MaterialExpressionObjectPositionWS,x=-1800,y=760)
    relative=expression(m,unreal.MaterialExpressionSubtract,x=-1550,y=650)
    link(world,'',relative,'A');link(pivot,'',relative,'B')
    height=expression(m,unreal.MaterialExpressionComponentMask,x=-1350,y=650)
    for channel,value in [('r',False),('g',False),('b',True),('a',False)]:height.set_editor_property(channel,value)
    link(relative,'',height,'')
    sway_height=expression(m,unreal.MaterialExpressionScalarParameter,'SwayHeight',-1350,800)
    sway_height.set_editor_property('default_value',300.)
    ratio=expression(m,unreal.MaterialExpressionDivide,x=-1150,y=650);link(height,'',ratio,'A');link(sway_height,'',ratio,'B')
    clamp=expression(m,unreal.MaterialExpressionSaturate,x=-1000,y=650);link(ratio,'',clamp,'')
    weight=expression(m,unreal.MaterialExpressionMultiply,x=-850,y=650);link(clamp,'',weight,'A');link(clamp,'',weight,'B')
    time=expression(m,unreal.MaterialExpressionTime,x=-1550,y=950)
    speed=expression(m,unreal.MaterialExpressionMultiply,x=-1350,y=950);speed.set_editor_property('const_b',1.3);link(time,'',speed,'A')
    phase_x=expression(m,unreal.MaterialExpressionComponentMask,x=-1550,y=1100)
    for channel,value in [('r',True),('g',False),('b',False),('a',False)]:phase_x.set_editor_property(channel,value)
    link(pivot,'',phase_x,'')
    phase=expression(m,unreal.MaterialExpressionMultiply,x=-1350,y=1100);phase.set_editor_property('const_b',.0013);link(phase_x,'',phase,'A')
    angle=expression(m,unreal.MaterialExpressionAdd,x=-1150,y=1000);link(speed,'',angle,'A');link(phase,'',angle,'B')
    sine=expression(m,unreal.MaterialExpressionSine,x=-1000,y=1000);sine.set_editor_property('period',6.283185);link(angle,'',sine,'')
    sway=expression(m,unreal.MaterialExpressionScalarParameter,'Sway',-1000,1150);sway.set_editor_property('default_value',12.)
    motion=expression(m,unreal.MaterialExpressionScalarParameter,'MotionEnabled',-1000,1250);motion.set_editor_property('default_value',1.)
    wave=expression(m,unreal.MaterialExpressionMultiply,x=-800,y=1000);link(sine,'',wave,'A');link(sway,'',wave,'B')
    gated=expression(m,unreal.MaterialExpressionMultiply,x=-650,y=1000);link(wave,'',gated,'A');link(motion,'',gated,'B')
    amount=expression(m,unreal.MaterialExpressionMultiply,x=-500,y=800);link(weight,'',amount,'A');link(gated,'',amount,'B')
    direction=expression(m,unreal.MaterialExpressionConstant3Vector,x=-500,y=1000)
    direction.set_editor_property('constant',unreal.LinearColor(1,.45,0,1))
    offset=expression(m,unreal.MaterialExpressionMultiply,x=-300,y=900);link(direction,'',offset,'A');link(amount,'',offset,'B')
    MAT.connect_material_property(offset,'',unreal.MaterialProperty.MP_WORLD_POSITION_OFFSET)
    MAT.recompile_material(m);save(m)

def creature_material():
    """Vertex-coloured PBR master for the procedural bosses (NexoBossVisuals.cpp).

    Vertex colours arrive gamma-encoded: BaseColor = VertexColor.RGB^2.2 * Tint, Emissive = EmissiveColor *
    VertexColor.A (the dragons' seam glow); Metallic and Roughness per part. Two-sided for wing membranes and capes."""
    if load('/Game/Nexo/Materials/M_NexoCreature'):return
    m=asset('M_NexoCreature','/Game/Nexo/Materials',unreal.Material,unreal.MaterialFactoryNew())
    m.set_editor_property('two_sided',True)
    color=expression(m,unreal.MaterialExpressionVertexColor,x=-1100,y=0)
    decode=expression(m,unreal.MaterialExpressionPower,x=-850,y=0);decode.set_editor_property('const_exponent',2.2)
    link(color,'',decode,'Base')
    tint=expression(m,unreal.MaterialExpressionVectorParameter,'Tint',-850,150)
    tint.set_editor_property('default_value',unreal.LinearColor(1,1,1,1))
    base=expression(m,unreal.MaterialExpressionMultiply,x=-600,y=0)
    link(decode,'',base,'A');link(tint,'',base,'B')
    MAT.connect_material_property(base,'',unreal.MaterialProperty.MP_BASE_COLOR)
    for name,value,prop,y in [('Metallic',.1,unreal.MaterialProperty.MP_METALLIC,250),('Roughness',.55,unreal.MaterialProperty.MP_ROUGHNESS,350)]:
        node=expression(m,unreal.MaterialExpressionScalarParameter,name,-600,y);node.set_editor_property('default_value',value)
        MAT.connect_material_property(node,'',prop)
    emission=expression(m,unreal.MaterialExpressionVectorParameter,'EmissiveColor',-850,500)
    emission.set_editor_property('default_value',unreal.LinearColor(0,0,0,1))
    glow=expression(m,unreal.MaterialExpressionMultiply,x=-600,y=500)
    link(emission,'',glow,'A');link(color,'A',glow,'B')
    MAT.connect_material_property(glow,'',unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    MAT.recompile_material(m);save(m)

def flame_material():
    """Additive breath cone for the dread dragons: EmissiveColor * VertexColor.A (fades along the cone) *
    Life * a facing falloff (1 - Fresnel) * a flicker running down the cone at Speed."""
    if load('/Game/Nexo/Materials/M_NexoFlame'):return
    m=asset('M_NexoFlame','/Game/Nexo/Materials',unreal.Material,unreal.MaterialFactoryNew())
    m.set_editor_property('two_sided',True)
    m.set_editor_property('shading_model',unreal.MaterialShadingModel.MSM_UNLIT)
    m.set_editor_property('blend_mode',unreal.BlendMode.BLEND_ADDITIVE)
    color=expression(m,unreal.MaterialExpressionVectorParameter,'EmissiveColor',-1200,0)
    color.set_editor_property('default_value',unreal.LinearColor(2.5,.4,.05,1))
    vertex=expression(m,unreal.MaterialExpressionVertexColor,x=-1200,y=200)
    life=expression(m,unreal.MaterialExpressionScalarParameter,'Life',-1200,350);life.set_editor_property('default_value',1.)
    fresnel=expression(m,unreal.MaterialExpressionFresnel,x=-1200,y=500);fresnel.set_editor_property('exponent',2.2)
    facing=expression(m,unreal.MaterialExpressionOneMinus,x=-1000,y=500);link(fresnel,'',facing,'')
    time=expression(m,unreal.MaterialExpressionTime,x=-1400,y=700)
    speed=expression(m,unreal.MaterialExpressionScalarParameter,'Speed',-1400,850);speed.set_editor_property('default_value',5.)
    run=expression(m,unreal.MaterialExpressionMultiply,x=-1200,y=750);link(time,'',run,'A');link(speed,'',run,'B')
    uv=expression(m,unreal.MaterialExpressionTextureCoordinate,x=-1400,y=950)
    along=expression(m,unreal.MaterialExpressionComponentMask,x=-1200,y=950)
    for channel,value in [('r',False),('g',True),('b',False),('a',False)]:along.set_editor_property(channel,value)
    link(uv,'',along,'')
    waves=expression(m,unreal.MaterialExpressionMultiply,x=-1000,y=950);waves.set_editor_property('const_b',14.);link(along,'',waves,'A')
    phase=expression(m,unreal.MaterialExpressionSubtract,x=-850,y=850);link(waves,'',phase,'A');link(run,'',phase,'B')
    sine=expression(m,unreal.MaterialExpressionSine,x=-700,y=850);sine.set_editor_property('period',6.283185);link(phase,'',sine,'')
    flicker=expression(m,unreal.MaterialExpressionMultiply,x=-550,y=850);flicker.set_editor_property('const_b',.3);link(sine,'',flicker,'A')
    lift=expression(m,unreal.MaterialExpressionAdd,x=-400,y=850);lift.set_editor_property('const_b',.8);link(flicker,'',lift,'A')
    fade=expression(m,unreal.MaterialExpressionMultiply,x=-900,y=200);link(vertex,'A',fade,'A');link(life,'',fade,'B')
    shaped=expression(m,unreal.MaterialExpressionMultiply,x=-700,y=300);link(fade,'',shaped,'A');link(facing,'',shaped,'B')
    lit=expression(m,unreal.MaterialExpressionMultiply,x=-500,y=300);link(shaped,'',lit,'A');link(lift,'',lit,'B')
    out=expression(m,unreal.MaterialExpressionMultiply,x=-300,y=100);link(color,'',out,'A');link(lit,'',out,'B')
    MAT.connect_material_property(out,'',unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    MAT.recompile_material(m);save(m)

try:
    for folder in ['Materials','Models','Textures','Maps']:mkdir('/Game/Nexo/'+folder)
    PBR=master_material('M_NexoPBR');GLOW=master_material('M_NexoGlow',glow=True);GLASS=master_material('M_NexoGlass',glass=True)
    TERRAIN=terrain_material()
    for model in json.loads((DATA/'models.json').read_text())['models']:import_model(model)
    landscapes()
    flora_material()
    creature_material()
    flame_material()
    subsystem=unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
    for world in json.loads((DATA/'worlds.json').read_text())['worlds']:
        path='/Game/Nexo/Maps/'+world['map']
        if not LIB.does_asset_exist(path):
            if not subsystem.new_level(path):raise RuntimeError('Map creation failed '+path)
            subsystem.save_current_level()
        REPORT['maps'].append(path)
    LIB.save_directory('/Game/Nexo',only_if_is_dirty=True,recursive=True)
    REPORT['status']='unreal-import-pass'
except Exception as error:
    REPORT['status']='unreal-import-fail';REPORT['error']=str(error)
    raise
finally:
    out=PROJECT/'Saved/NexoQA';out.mkdir(parents=True,exist_ok=True)
    (out/'import-report.json').write_text(json.dumps(REPORT,indent=2)+'\n')
    unreal.log(json.dumps(REPORT))

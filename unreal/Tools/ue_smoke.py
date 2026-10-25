"""Asset-only Unreal Editor smoke. It deliberately does not certify gameplay or networking."""
import json
from pathlib import Path
import unreal
PROJECT=Path(unreal.Paths.project_dir())
DATA=PROJECT/'Content/Data'
OUT=PROJECT/'Saved/NexoQA'
report={'status':'running','scope':'Unreal asset types, skeleton references, animation lengths, material instances and map packages; no PIE, rendered-frame or multiplayer acceptance','models':[],'maps':[]}
try:
    imported=json.loads((OUT/'import-report.json').read_text())
    if imported.get('status')!='unreal-import-pass':raise RuntimeError('Complete successful import report required')
    models=json.loads((DATA/'models.json').read_text())['models']
    for model in models:
        path=model['package']+'/'+model['asset']
        mesh=unreal.load_asset(path)
        expected=unreal.SkeletalMesh if model['skeletal'] else unreal.StaticMesh
        if not isinstance(mesh,expected):raise RuntimeError('Wrong or missing real imported asset '+path)
        if model['skeletal'] and mesh.get_editor_property('skeleton') is None:raise RuntimeError('Missing skeleton '+path)
        for clip in model['clips']:
            name='A_'+model['name']+'_'+clip.replace('-','_')
            animation=unreal.load_asset(model['package']+'/'+name)
            if not isinstance(animation,unreal.AnimSequence):raise RuntimeError('Missing animation '+name)
            if animation.get_editor_property('sequence_length')<=0:raise RuntimeError('Zero-length animation '+name)
            if animation.get_editor_property('skeleton')!=mesh.get_editor_property('skeleton'):raise RuntimeError('Animation skeleton mismatch '+name)
        slots=mesh.get_editor_property('materials' if model['skeletal'] else 'static_materials')
        if not slots:raise RuntimeError('No materials '+path)
        for slot in slots:
            if not isinstance(slot.get_editor_property('material_interface'),unreal.MaterialInstanceConstant):raise RuntimeError('Unassigned imported PBR material '+path)
        report['models'].append({'id':model['id'],'clips':len(model['clips']),'materials':len(slots)})
    for record in json.loads((DATA/'worlds.json').read_text())['worlds']:
        path='/Game/Nexo/Maps/'+record['map']
        if not isinstance(unreal.load_asset(path),unreal.World):raise RuntimeError('Missing map package '+path)
        report['maps'].append(path)
    # Worldscale flora meshes are built at runtime; their shared master material must exist.
    for material in ['M_NexoFlora','M_NexoTerrain']:
        if not isinstance(unreal.load_asset('/Game/Nexo/Materials/'+material),unreal.Material):raise RuntimeError('Missing Worldscale material '+material)
    report['status']='unreal-asset-smoke-pass'
except Exception as error:
    report['status']='unreal-asset-smoke-fail';report['error']=str(error);raise
finally:
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'asset-smoke-report.json').write_text(json.dumps(report,indent=2)+'\n')
    unreal.log(json.dumps(report))

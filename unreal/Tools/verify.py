"""Run available migration checks and clearly separate absent Unreal SDK from tested work.

python3 unreal/Tools/verify.py [--require-prepared] [--require-engine]
This does not compile the Unreal module; bootstrap.sh/.ps1 do that on an engine-equipped machine.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'build/unreal'

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--require-prepared',action='store_true');parser.add_argument('--require-engine',action='store_true')
    args=parser.parse_args();OUT.mkdir(parents=True,exist_ok=True)
    report={'scope':'Portable C++ rules and migration data checks. Unreal build/import/render/network acceptance is separate.','checks':[],'unreal':{'status':'not-run'}}
    try:
        compiler=shutil.which('g++') or shutil.which('clang++')
        if not compiler:raise RuntimeError('A C++17 compiler is required for portable rule checks')
        binary=OUT/('native-rules.exe' if os.name=='nt' else 'native-rules')
        subprocess.run([compiler,'-std=c++17','-Wall','-Wextra','-Werror','-I'+str(ROOT/'unreal/Source/NexoMMORPG/Public'),str(ROOT/'unreal/Tests/rules.cpp'),'-o',str(binary)],check=True)
        subprocess.run([str(binary)],check=True);report['checks'].append({'check':'portable-rules','status':'pass'})
        flora=OUT/('native-flora.exe' if os.name=='nt' else 'native-flora')
        subprocess.run([compiler,'-std=c++17','-Wall','-Wextra','-Werror','-Wshadow','-I'+str(ROOT/'unreal/Source/NexoMMORPG/Public'),str(ROOT/'unreal/Tests/flora.cpp'),'-o',str(flora)],check=True)
        subprocess.run([str(flora)],check=True);report['checks'].append({'check':'portable-worldscale-flora','status':'pass','scope':'Geometry, winding, budgets and scatter rules in standalone C++; no Unreal mesh build'})
        for name,check,scope in [('open_world','portable-open-world','Godot RNG port, explorable radii, POI layouts, loot, prices and quest rules in standalone C++; layouts not yet diffed against a Godot run'),
                                 ('combat','portable-combat-tuning','Ability table, cooldown scale, burns, telegraph, camp alert, melee, guard and dodge rules in standalone C++'),
                                 ('dungeons','portable-boss-dungeons','Hypergod and Hyperdrache health, Hyperform, rewards, hyper-ability hit tests and signature choice in standalone C++'),
                                 ('bosses','portable-procedural-bosses','Dread dragon rig, meshes (triangle counts equal to Godot), CPU skinning and clips; Nexus Warden armor parts, joints and clips in standalone C++; no Unreal rendering'),
                                 ('controls','portable-controls','Rebindable keys with conflict release, reserved Escape, device glyphs and the boss bar ghost in standalone C++'),
                                 ('heroes','portable-hero-classes','Hero class stats, rage, ambush, armor, last stand, regeneration, cones and pulses in standalone C++')]:
            binary_path=OUT/(('native-'+name+'.exe') if os.name=='nt' else ('native-'+name))
            subprocess.run([compiler,'-std=c++17','-Wall','-Wextra','-Werror','-Wshadow','-I'+str(ROOT/'unreal/Source/NexoMMORPG/Public'),str(ROOT/'unreal/Tests'/(name+'.cpp')),'-o',str(binary_path)],check=True)
            subprocess.run([str(binary_path)],check=True);report['checks'].append({'check':check,'status':'pass','scope':scope})
        # Shared heightfields: decompress here (the engine uses FCompression) and check the reference probes.
        terrain_meta=ROOT/'unreal/Content/Data/terrain.json'
        if terrain_meta.is_file():
            import gzip
            meta=json.loads(terrain_meta.read_text());(OUT/'terrain').mkdir(exist_ok=True);lines=[str(len(meta['regions']))]
            worlds=json.loads((terrain_meta.parent/'worlds.json').read_text(encoding='utf-8'))['worlds']
            realms=json.loads((terrain_meta.parent/'realms.json').read_text(encoding='utf-8'))['realms']
            expected={world['id'] for world in worlds+realms}
            if len(expected)!=len(worlds)+len(realms) or set(meta['regions'])!=expected:
                raise RuntimeError('Expected one heightfield per campaign region, realm and planet')
            for region,info in meta['regions'].items():
                raw=OUT/'terrain'/(region+'.raw');raw.write_bytes(gzip.decompress((ROOT/'unreal/Content/Data/terrain'/(region+'.bin.gz')).read_bytes()))
                water=info.get('water',{});level=water.get('level');probes=info.get('probes',[])
                lines.append('%s %s %r %r %s %r %d'%(region,raw,info['min'],info['max'],water.get('kind','none'),0.0 if level is None else level,len(probes)))
                lines.extend('%r %r %r'%tuple(p) for p in probes)
            listing=OUT/'terrain'/'probes.txt';listing.write_text('\n'.join(lines)+'\n')
            binary_path=OUT/('native-terrain.exe' if os.name=='nt' else 'native-terrain')
            subprocess.run([compiler,'-std=c++17','-Wall','-Wextra','-Werror','-Wshadow','-I'+str(ROOT/'unreal/Source/NexoMMORPG/Public'),str(ROOT/'unreal/Tests/terrain.cpp'),'-o',str(binary_path)],check=True)
            subprocess.run([str(binary_path),str(listing)],check=True);report['checks'].append({'check':'portable-terrain','status':'pass','scope':'Shared region heightfields sampled in standalone C++ against terrain.json probes; no Unreal landscape build'})
        command=[sys.executable,str(ROOT/'unreal/Tests/test_data.py')]
        if args.require_prepared:command.append('--require-prepared')
        subprocess.run(command,check=True);report['checks'].append({'check':'migration-data','status':'pass','preparedRequired':args.require_prepared})
        subprocess.run([sys.executable,str(ROOT/'unreal/Tests/test_android_packaging.py')],check=True)
        report['checks'].append({'check':'android-artifact-gates','status':'pass','scope':'Mocked UAT and ZIP fixtures; no APK compilation or device run'})
        engine_root=os.environ.get('UE_ROOT')
        if not engine_root:report['unreal']['reason']='UE_ROOT is unset; no Unreal Editor/SDK build was run'
        else:
            engine=Path(engine_root)
            editors=[engine/'Engine/Binaries/Linux/UnrealEditor-Cmd',engine/'Engine/Binaries/Win64/UnrealEditor-Cmd.exe',engine/'Engine/Binaries/Mac/UnrealEditor.app/Contents/MacOS/UnrealEditor']
            version=engine/'Engine/Build/Build.version'
            if not version.is_file() or not any(p.is_file() for p in editors):report['unreal']['reason']='UE_ROOT does not contain an Unreal Editor installation'
            else:
                info=json.loads(version.read_text());report['unreal']['installationVersion']={k:info.get(k) for k in ['MajorVersion','MinorVersion','PatchVersion']}
                compatible=info.get('MajorVersion')==5 and info.get('MinorVersion',0)>=6
                report['unreal']['reason']='Engine installation found; run bootstrap and runtime/multiplayer acceptance separately' if compatible else 'Unreal Engine 5.6 or newer is required'
                report['unreal']['installationPresent']=compatible
        report['status']='available-checks-pass'
        if args.require_engine and not report['unreal'].get('installationPresent'):
            report['status']='blocked';return 2
        return 0
    except (RuntimeError,subprocess.CalledProcessError) as error:
        report['status']='fail';report['error']=str(error);return 1
    finally:
        (OUT/'verification.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))

if __name__=='__main__':sys.exit(main())

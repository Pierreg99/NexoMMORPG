// Rebuild the detailed Scout pair with the same 16 joint/3 animation contract.
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
const root=fileURLToPath(new URL('../',import.meta.url));
const result=spawnSync(process.env.BLENDER||'blender',['--background','--factory-startup','--python-exit-code','1','--python',resolve(root,'tools/blender/build_scout_pilots.py')],{cwd:root,stdio:'inherit',env:{...process.env,XDG_CONFIG_HOME:process.env.XDG_CONFIG_HOME||'/tmp/nexo-blender-config'}});
if(result.status!==0)process.exit(result.status||1);
for(const variant of ['full','mini']){
  const path=resolve(root,`assets/characters/pilot/nexus-scout-${variant}-v1.glb`),bytes=readFileSync(path);
  const jsonSize=bytes.readUInt32LE(12),gltf=JSON.parse(bytes.subarray(20,20+jsonSize));
  gltf.animations.sort((a,b)=>['Idle','Walk','Run'].indexOf(a.name)-['Idle','Walk','Run'].indexOf(b.name));
  gltf.extras={...gltf.extras,conceptId:'chr-nexus-scout-001',mini:variant==='mini',modelStatus:'3d-pilot-not-game-ready',geometry:'Original anatomical armored mesh, fingers, seams, articulated plates and photographic PBR'};
  const json=Buffer.from(JSON.stringify(gltf)),padding=Buffer.alloc((4-json.length%4)%4,32),binary=bytes.subarray(20+jsonSize);
  const out=Buffer.alloc(20+json.length+padding.length+binary.length);
  bytes.copy(out,0,0,20);out.writeUInt32LE(out.length,8);out.writeUInt32LE(json.length+padding.length,12);
  json.copy(out,20);padding.copy(out,20+json.length);binary.copy(out,20+json.length+padding.length);writeFileSync(path,out);
}

// Khronos official semantic validation of both Nexus Scout pilots.
// Install: (cd tools/validate && npm ci). No GPU test and no claim of E0 until run.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {resolve,dirname,basename} from 'node:path';
import {fileURLToPath} from 'node:url';
import validator from 'gltf-validator';
const base=resolve(dirname(fileURLToPath(import.meta.url)),'../..');
const manifest=JSON.parse(readFileSync(resolve(base,'data/character-pilot-models.json'),'utf8'));
const rows=[];let failed=false;
for(const m of manifest.assets){
 let row={id:m.id,file:m.file};
 try{
  const b=readFileSync(resolve(base,m.file));
  const report=await validator.validateBytes(new Uint8Array(b),{uri:basename(m.file),format:'glb',maxIssues:0,writeTimestamp:false});
  const iss=report.issues||{};
  row={...row,bytes:b.length,errors:iss.numErrors||0,warnings:iss.numWarnings||0,infos:iss.numInfos||0,issues:iss.messages||[]};
  if(row.errors||row.warnings)failed=true;
 }catch(e){
  row={...row,errors:1,warnings:0,issues:[{code:'VALIDATOR_EXCEPTION',message:String(e)}]};failed=true;
 }
 rows.push(row);
 console.log((row.errors||row.warnings?'FAIL ':'VALID ')+m.id+' E'+row.errors+'/W'+row.warnings);
 for(const i of row.issues)console.log('  '+i.code+': '+i.message);
}
const dest=resolve(base,'build/nexus-scout-validator-report.json');
mkdirSync(dirname(dest),{recursive:true});
writeFileSync(dest,JSON.stringify({schemaVersion:1,records:rows,gate:'E0/W0 required',passed:!failed,scope:'Khronos validator; no runtime/GPU/Blender/device claims'},null,2)+'\n');
if(failed)process.exitCode=1;

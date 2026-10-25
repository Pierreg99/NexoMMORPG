// Dependency-free repo audit. Metadata / PNG headers only; not a 3D runtime test.
import {readFileSync,readdirSync,existsSync,statSync} from 'node:fs';
import {resolve,dirname,join,sep,extname} from 'node:path';
import {fileURLToPath} from 'node:url';
const base=resolve(dirname(fileURLToPath(import.meta.url)),'..'),errors=[];
const test=(ok,msg)=>{if(!ok)errors.push(msg);},json=p=>JSON.parse(readFileSync(join(base,p),'utf8'));
function local(p){
 if(typeof p!=='string'||!p||p.startsWith('/')||p.includes('\\')||/^[a-z]+:/i.test(p))return null;
 const x=resolve(base,p);return x.startsWith(base+sep)?x:null;
}
function file(p,type,ext){
 const x=local(p);test(Boolean(x),type+': unsafe '+String(p));if(!x)return false;
 if(ext)test(extname(p).toLowerCase()===ext,type+': invalid suffix '+p);
 const ok=existsSync(x)&&statSync(x).isFile();test(ok,type+': missing '+p);return ok;
}
const catalog=json('assets/models/catalog.json'),pilot=json('data/character-pilot-models.json'),skins=json('data/character-skins-v1.json'),batch=json('data/character-production-batch-01.json');
const authored=json('tools/blender/models.json').models.map(model=>model.id).sort();
test(JSON.stringify(catalog.assets?.map(model=>model.id).sort())===JSON.stringify(authored),'Main model catalog differs from authored model definitions');
const ids=new Set(),modelFiles=new Set();
const overdrive=json('data/precision-overdrive.json');
const species=[...catalog.assets,...pilot.assets].filter(m=>['avatar','creature','mount','fauna'].includes(m.category)).map(m=>m.id).sort();
test(JSON.stringify(overdrive.models.map(m=>m.id).sort())===JSON.stringify(species),'Overdrive profiles must cover every character and species exactly once');
const roles=[...new Set(skins.skins.map(s=>s.role))].sort();
test(JSON.stringify(overdrive.classes.map(c=>c.id).sort())===JSON.stringify(roles),'Overdrive class styles differ from the ten authored cosmetic roles');
test(new Set(overdrive.classes.map(c=>c.motif)).size===roles.length,'Class styles need distinct equipment motifs');
for(const m of catalog.assets||[]){
 test(typeof m.id==='string'&&/^[a-z0-9-]+$/.test(m.id)&&!ids.has(m.id),'invalid/duplicate model ID '+m.id);ids.add(m.id);
 if(file(m.file,'GLB','.glb'))modelFiles.add(m.file);
 if(m.preview!==null&&m.preview!==undefined)file(m.preview,'Model preview','.png');
}
test(pilot.assets?.length===2,'Pilot catalog requires Full + Mini');const variants=new Set();
for(const m of pilot.assets||[]){
 test(!ids.has(m.id),'duplicate pilot ID '+m.id);ids.add(m.id);
 test(m.category==='avatar'&&m.modelStatus==='3d-pilot-not-game-ready','invalid pilot status '+m.id);
 test(['full','mini'].includes(m.variant)&&!variants.has(m.variant),'bad/duplicate pilot variant '+m.variant);variants.add(m.variant);
 if(file(m.file,'pilot GLB','.glb'))modelFiles.add(m.file);
}
test(variants.size===2,'Missing full/mini pilot pair');
test(skins.skins?.length===100&&skins.counts?.full===100&&skins.counts?.mini===100,'100+100 catalog count mismatch');
const full=new Set(),minis=new Set();
for(const s of skins.skins||[]){
 test(!full.has(s.id),'duplicate full design '+s.id);full.add(s.id);
 test(!minis.has(s.mini?.id),'duplicate mini design '+s.mini?.id);minis.add(s.mini?.id);
 test(s.modelStatus==='not-modeled'&&s.glbPath===null&&s.miniGlbPath===null,'unapproved skin status '+s.id);
 file(s.concept?.path,'Full concept','.svg');file(s.mini?.conceptPath,'Mini concept','.svg');
}
test(batch.schemaVersion==='1.0.0'&&batch.sourceCatalog==='data/character-skins-v1.json','invalid batch metadata');
test(batch.pairs?.length===12,'Expected first batch of twelve pairs');
const batchIds=new Set();
for(const p of batch.pairs||[]){
 test(full.has(p.fullId)&&minis.has(p.miniId),'Unknown batch pair '+p.fullId);
 test(!batchIds.has(p.fullId),'Repeated batch pair '+p.fullId);batchIds.add(p.fullId);
 test(['concept-only','modelled-pilot','production-approved'].includes(p.stage),'Invalid stage '+p.fullId);
 if(p.stage==='modelled-pilot')test(modelFiles.has(p.fullGlb)&&modelFiles.has(p.miniGlb),'Pilot files absent '+p.fullId);
 if(p.stage==='concept-only')test(p.fullGlb===null&&p.miniGlb===null,'Concept incorrectly has GLB '+p.fullId);
 if(p.stage==='production-approved')
  for(const gate of ['khronosValidator','desktopBrowser','androidDevice','artistReview','rightsReview'])
   test(p.qa?.[gate]==='pass','No approval at gate '+gate+' for '+p.fullId);
}
const pngs=[];
function walk(dir){for(const d of readdirSync(join(base,dir),{withFileTypes:true})){
 const p=join(dir,d.name);if(d.isDirectory())walk(p);else if(d.isFile()&&d.name.toLowerCase().endsWith('.png'))pngs.push(p);
}}
for(const p of ['assets','docs','client'])if(existsSync(join(base,p)))walk(p);
for(const p of pngs){
 const b=readFileSync(join(base,p));
 test(b.length>=33&&b.subarray(0,8).toString('hex')==='89504e470d0a1a0a','Invalid PNG signature '+p);
 if(b.length<33)continue;
 test(b.toString('ascii',12,16)==='IHDR','PNG IHDR missing '+p);
 const w=b.readUInt32BE(16),h=b.readUInt32BE(20);
 test(w>0&&h>0&&w<=8192&&h<=8192,'Bad PNG dimensions '+p);
}
let links=0;const md=readFileSync(join(base,'README.md'),'utf8');
for(const match of md.matchAll(/!?\[[^\]]*\]\(([^)]+)\)/g)){
 const href=match[1].trim();if(/^(https?:|mailto:|data:|#)/i.test(href))continue;
 const path=href.split('?')[0].split('#')[0];if(!path)continue;
 const x=local(decodeURIComponent(path));test(Boolean(x)&&existsSync(x),'Dead README link '+href);links++;
}
const result={status:errors.length?'fail':'pass',counts:{catalogModels:catalog.assets?.length,pilotModels:pilot.assets?.length,conceptPairs:skins.skins?.length,plannedPairs:batch.pairs?.length,pngHeaders:pngs.length,readmeLinks:links},errors,scope:'metadata, files, PNG headers, README links; no glTF semantics/WebGL/Blender/Android'};
console.log(JSON.stringify(result,null,2));if(errors.length)process.exitCode=1;

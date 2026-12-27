// Pure Node.js static distribution builder. No npm install, bundler, CDN or engine build.
import {copyFileSync,existsSync,lstatSync,mkdirSync,readFileSync,readdirSync,rmSync,statSync,writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {dirname,extname,isAbsolute,relative,resolve,sep} from 'node:path';
import {fileURLToPath} from 'node:url';
import {AURALIS_PROPS} from '../client/logic/auralisSlice.mjs';
import {REGION_DEFINITIONS} from '../client/logic/regionTerrain.mjs';

const root=fileURLToPath(new URL('../',import.meta.url));
const args=process.argv.slice(2),options={profile:'play',out:'build/web'};
for(let i=0;i<args.length;i++){
  if(args[i]==='--help'){console.log('node scripts/build-web.mjs [--profile play|full] [--out build/web]\nThe output directory must be inside build/ and is replaced.');process.exit(0);}
  if(!['--profile','--out'].includes(args[i])||!args[i+1])throw Error('Unknown/missing argument: '+args[i]);
  options[args[i].slice(2)]=args[++i];
}
if(!['play','full'].includes(options.profile))throw Error('Profile must be play or full');
const output=resolve(root,options.out),build=resolve(root,'build');
if(!output.startsWith(build+sep)||output===build)throw Error('Output must be a child directory of build/; other directories are never removed');
// A lexical prefix is insufficient when an existing parent redirects outside build/.
// Inspect links themselves (including dangling ones) before any destructive operation.
let ancestor=build;
for(const segment of ['',...relative(build,output).split(sep)]){
  if(segment)ancestor=resolve(ancestor,segment);
  const entry=lstatSync(ancestor,{throwIfNoEntry:false});
  if(entry?.isSymbolicLink())throw Error('Refusing output through symbolic link: '+relative(root,ancestor));
  if(entry&&!entry.isDirectory())throw Error('Output ancestors must be directories: '+relative(root,ancestor));
}
const started=performance.now();
rmSync(output,{recursive:true,force:true});mkdirSync(output,{recursive:true});
const copied=new Set();
function copy(path){
  if(isAbsolute(path)||path.split(/[\\/]/).includes('..'))throw Error('Unsafe source path '+path);
  const source=resolve(root,path),destination=resolve(output,path);
  if(!statSync(source).isFile())throw Error('Not a source file: '+path);
  mkdirSync(dirname(destination),{recursive:true});copyFileSync(source,destination);copied.add(path);
}
function tree(directory,filter=()=>true){
  for(const entry of readdirSync(resolve(root,directory),{withFileTypes:true})){
    const path=directory+'/'+entry.name;
    if(entry.isDirectory())tree(path,filter);else if(filter(path))copy(path);
  }
}
function json(path,value){mkdirSync(dirname(resolve(output,path)),{recursive:true});writeFileSync(resolve(output,path),JSON.stringify(value,null,2)+'\n');copied.add(path);}
for(const file of ['client/play-glb.html','client/models-viewer.html','client/gallery.html','client/gallery.mjs','client/gallery.css','client/gallery-logic.mjs','client/styles/auralis.css','client/styles/world-hud.css','client/styles/combat-hud.css','client/styles/rpg-hud.css','client/styles/mmo-hud.css','client/styles/hyperreal-hud.css','data/world-regions.json','data/character-skins.json','data/precision-overdrive.json','data/dragons.json'])copy(file);
tree('client/quick');tree('client/graphics',path=>path.endsWith('.mjs'));tree('client/logic',path=>path.endsWith('.mjs'));tree('client/presentation',path=>path.endsWith('.mjs'));tree('client/vendor/three');
copy('assets/previews/world/auralis.png');

const catalog=JSON.parse(readFileSync(resolve(root,'assets/models/catalog.json'),'utf8'));
const pilots=JSON.parse(readFileSync(resolve(root,'data/character-pilot-models.json'),'utf8'));
const props=new Set(AURALIS_PROPS.map(p=>p.id));
const selected=catalog.assets.filter(model=>options.profile==='full'||['avatar','creature'].includes(model.category)||props.has(model.id)||model.id==='item-crystal');
const withoutPreview=({preview,...model})=>model;
for(const entry of [...selected,...pilots.assets])copy(entry.file);
json('assets/models/catalog.json',{...catalog,categories:[...new Set(selected.map(m=>m.category))],assets:selected.map(withoutPreview),distribution:options.profile});
json('data/character-pilot-models.json',{...pilots,assets:pilots.assets.map(withoutPreview)});

tree('assets/textures/auralis');
const physical=JSON.parse(readFileSync(resolve(root,'assets/textures/physical/manifest.json'),'utf8'));
const grounds=new Set(Object.values(REGION_DEFINITIONS).map(region=>region.ground).filter(Boolean));for(const extra of ['dark_rock_02','metal_plate','denim_fabric','brown_leather'])grounds.add(extra);
const selectedTextures={};
for(const ground of grounds){
  const record=physical.assets[ground];if(!record)throw Error('Unknown environment texture set '+ground);
  selectedTextures[ground]=record;for(const value of Object.values(record.files))copy(value.path);
}
json('assets/textures/physical/manifest.json',{...physical,assets:selectedTextures,distribution:'Environment texture subset; additional material textures are embedded in GLBs.'});
writeFileSync(resolve(output,'assets/textures/physical/README.md'),'# Physical environment textures\n\nCC0 1.0, Poly Haven. The accompanying manifest retains original source URLs and SHA256 for the included environment subset. Other model textures are embedded in the GLBs.\n');
copied.add('assets/textures/physical/README.md');
if(existsSync(resolve(root,'data/gallery-index.json'))){const gi=JSON.parse(readFileSync(resolve(root,'data/gallery-index.json'),'utf8'));const included=gi.items.filter(item=>copied.has(item.path));const counts=new Map();for(const item of included)counts.set(item.categoryId,(counts.get(item.categoryId)||0)+1);json('data/gallery-index.json',{...gi,totalCount:included.length,categories:gi.categories.filter(c=>counts.has(c.id)).map(c=>({...c,count:counts.get(c.id)})),items:included,distribution:options.profile});}
writeFileSync(resolve(output,'index.html'),'<!doctype html>\n<html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="refresh" content="0;url=./client/quick/"><title>NEXO</title><link rel="icon" href="data:,"></head><body><a href="./client/quick/">NEXO · Expedition starten</a></body></html>\n');
copied.add('index.html');

// Reject unresolved runtime dependencies before an artifact can be published.
const missing=[];
function dependency(specifier,from){
  if(!specifier||/^(data:|blob:|#)/.test(specifier))return;
  if(/^https?:/.test(specifier)){missing.push(from+': external runtime URL '+specifier);return;}
  let target;
  if(specifier==='three')target=resolve(output,'client/vendor/three/build/three.module.js');
  else if(specifier.startsWith('three/addons/'))target=resolve(output,'client/vendor/three/examples/jsm',specifier.slice(13));
  else if(specifier.startsWith('./')||specifier.startsWith('../'))target=resolve(dirname(resolve(output,from)),specifier.split(/[?#]/)[0]);
  else return;
  if(!target.startsWith(output+sep)||!existsSync(target))missing.push(from+' -> '+specifier);
}
for(const path of copied){
  if(!['.mjs','.js','.html','.css'].includes(extname(path)))continue;
  const source=readFileSync(resolve(output,path),'utf8');
  for(const match of source.matchAll(/(?:^|\n)\s*(?:import|export)\s+(?:[^'";]*?\s+from\s*)?['"]([^'"]+)['"]/g))dependency(match[1],path);
  if(path.endsWith('.html'))for(const match of source.matchAll(/\b(?:src|href)=["']([^"']+)["']/g))dependency(match[1],path);
  if(path.endsWith('.css'))for(const match of source.matchAll(/url\(["']?([^)'"\s]+)["']?\)/g))dependency(match[1],path);
}
for(const entry of [...selected,...pilots.assets]){
  const bytes=readFileSync(resolve(output,entry.file));
  if(bytes.readUInt32LE(0)!==0x46546c67)throw Error('Not a binary glTF: '+entry.file);
  const gltf=JSON.parse(bytes.subarray(20,20+bytes.readUInt32LE(12)).toString());
  if([...(gltf.images||[]),...(gltf.buffers||[])].some(value=>value.uri&&!value.uri.startsWith('data:')))throw Error('Non-embedded GLB dependency: '+entry.file);
}
if(missing.length)throw Error('Incomplete standalone artifact:\n'+missing.join('\n'));
const webManifest=JSON.parse(readFileSync(resolve(output,'client/quick/manifest.webmanifest'),'utf8'));
for(const icon of webManifest.icons)dependency(icon.src,'client/quick/manifest.webmanifest');
if(missing.length)throw Error('Missing PWA icon: '+missing.join('\n'));
const files=[...copied].sort().map(path=>{
  const data=readFileSync(resolve(output,path));return {path,bytes:data.length,sha256:createHash('sha256').update(data).digest('hex')};
});
const manifest={schemaVersion:1,profile:options.profile,browserRegions:Object.keys(REGION_DEFINITIONS),models:selected.length+pilots.assets.length,files};
json('asset-manifest.json',manifest);
const report={status:'static-artifact-built',profile:options.profile,output:relative(root,output),models:manifest.models,browserRegions:manifest.browserRegions.length,files:files.length,payloadBytes:files.reduce((sum,f)=>sum+f.bytes,0),buildMilliseconds:Math.round(performance.now()-started),scope:'Static MJS/WebGL browser prototype; eight browser regions, local Auralis quest/save. No native Godot/Unreal build, online backend or physical-device acceptance.'};
json('build-report.json',report);console.log(JSON.stringify(report,null,2));

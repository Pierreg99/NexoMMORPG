import assert from 'node:assert/strict';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
const c=JSON.parse(readFileSync('data/character-skins-v1.json','utf8'));
assert.equal(c.skins.length,100,'100 Full-Skin records');
assert.equal(c.counts.full,100);
assert.equal(c.counts.mini,100);
const ids=new Set(),minis=new Set(),groups=new Map(),regions=new Map();
for(const [i,s] of c.skins.entries()){
 assert.equal(s.sequence,i+1);
 assert.ok(!ids.has(s.id),'Repeated full ID'); ids.add(s.id);
 assert.ok(s.mini?.id&&!minis.has(s.mini.id),'Missing/repeated mini ID');minis.add(s.mini.id);
 assert.equal(s.modelStatus,'not-modeled');
 assert.equal(s.glbPath,null); assert.equal(s.miniGlbPath,null);
 for(const path of [s.concept.path,s.mini.conceptPath]){
  assert.ok(path.endsWith('.svg')&&existsSync(path),'Missing SVG: '+path);
  const svg=readFileSync(path,'utf8');
  assert.match(svg,/^<svg xmlns="http:\/\/www\.w3\.org\/2000\/svg"/);
  assert.match(svg,/<\/svg>\s*$/);
 }
 assert.ok(s.concept.prompt.length>70&&s.mini.prompt.length>70);
 for(const color of Object.values(s.visual.palette))assert.match(color,/^#[\da-fA-F]{6}$/);
 groups.set(s.collection,(groups.get(s.collection)||0)+1);
 regions.set(s.region,(regions.get(s.region)||0)+1);
}
assert.equal(ids.size,100);assert.equal(minis.size,100);
assert.equal(groups.size,10);for(const count of groups.values())assert.equal(count,10);
for(const r of c.regions)assert.equal(regions.get(r.id),r.count);
assert.equal(readFileSync('data/character-skins-v1.csv','utf8').trimEnd().split('\n').length,101);
assert.equal(readdirSync('assets/characters/contact-sheets').filter(p=>p.endsWith('.svg')).length,10);
assert.ok(existsSync('assets/characters/skin-100-mini-100-overview.svg'));
function validateGLB(path,mini){
 const b=readFileSync(path);
 assert.equal(b.readUInt32LE(0),0x46546c67,'GLB magic');
 assert.equal(b.readUInt32LE(4),2,'GLB version');
 assert.equal(b.readUInt32LE(8),b.length,'GLB total length');
 const n=b.readUInt32LE(12);
 assert.equal(b.readUInt32LE(16),0x4e4f534a,'GLB JSON chunk');
 const g=JSON.parse(b.subarray(20,20+n).toString('utf8'));
 assert.equal(g.asset.version,'2.0');
 assert.equal(g.skins.length,1);assert.equal(g.skins[0].joints.length,7);
 assert.deepEqual(g.animations.map(a=>a.name),['Idle','Walk','Run']);
 assert.ok(g.meshes[0].primitives.length>0);
 const offset=20+n,size=b.readUInt32LE(offset);
 assert.equal(b.readUInt32LE(offset+4),0x004e4942,'GLB BIN chunk');
 assert.equal(offset+8+size,b.length,'GLB final chunk');
 assert.ok(g.buffers[0].byteLength<=size);
 for(const view of g.bufferViews)assert.ok((view.byteOffset||0)+view.byteLength<=size);
 assert.equal(Boolean(g.extras.isMini),mini);
}
validateGLB('assets/characters/base/nexo-humanoid-v1-blockout.glb',false);
validateGLB('assets/characters/base/nexo-mini-v1-blockout.glb',true);
console.log('OK: 100 full + 100 mini SVGs, 10 collections, CSV and 2 GLB containers');
console.log('Not tested: Khronos glTF Validator, browser playback, Blender deformation or GPU performance');

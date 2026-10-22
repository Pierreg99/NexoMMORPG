// Structural GLB2 validator for 3D pilot meshes. Not a substitute for Khronos validator / actual GPU preview.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const data=JSON.parse(readFileSync('data/character-pilot-models.json','utf8'));
const characteristics=[];
for(const item of data.assets){
 const bytes=readFileSync(item.file);
 const dv=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
 assert.equal(dv.getUint32(0,true),0x46546c67);
 assert.equal(dv.getUint32(4,true),2);
 assert.equal(dv.getUint32(8,true),bytes.length);
 const jsonLen=dv.getUint32(12,true);
 assert.equal(dv.getUint32(16,true),0x4e4f534a);
 const body=JSON.parse(bytes.subarray(20,20+jsonLen).toString('utf8'));
 assert.equal(body.asset.version,'2.0');
 assert.equal(body.skins.length,1);
 assert.equal(body.skins[0].joints.length,16);
 assert.equal(body.skins[0].inverseBindMatrices>=0,true);
 assert.deepEqual(body.animations.map(a=>a.name),['Idle','Walk','Run']);
 assert.ok(body.materials.length>=9);
 const chunkOffset=20+jsonLen;
 assert.equal(dv.getUint32(chunkOffset+4,true),0x004e4942);
 const binaryLength=dv.getUint32(chunkOffset,true);
 assert.equal(chunkOffset+8+binaryLength,bytes.length);
 assert.equal(body.buffers[0].byteLength,binaryLength);
 assert.equal(body.nodes.filter(n=>n.mesh!==undefined).length,1);
 const triangles=body.meshes.flatMap(m=>m.primitives).reduce((sum,p)=>{
   for(const attr of ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'])assert.ok(p.attributes[attr]>=0);
   const a=body.accessors[p.attributes.POSITION];
   assert.ok(a.count===body.accessors[p.attributes.JOINTS_0].count);
   assert.ok(a.count>2);
   return sum+body.accessors[p.indices].count/3;
 },0);
 assert.ok(triangles>1500);
 for(const view of body.bufferViews)assert.ok(view.byteOffset+view.byteLength<=binaryLength);
 assert.equal(body.extras.conceptId,data.conceptId);
 assert.equal(Boolean(body.extras.mini),item.variant==='mini');
 characteristics.push({id:item.id,size:bytes.length,triangles,clips:body.animations.length});
}
assert.notEqual(characteristics[0].size,characteristics[1].size);
console.log('OK: Two distinct, skinned 3D pilot GLBs with 16 bones, material surfaces and Idle/Walk/Run. Not GPU-approved.');
console.log(characteristics);

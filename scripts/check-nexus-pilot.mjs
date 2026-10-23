// Structural GLB2 validator for 3D pilot meshes. Not a substitute for Khronos validator / actual GPU preview.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {createHash} from 'node:crypto';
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
 assert.ok(body.nodes.filter(n=>n.mesh!==undefined).length>=7,'expected separate crafted body slots');
 const triangles=body.meshes.flatMap(m=>m.primitives).reduce((sum,p)=>{
   for(const attr of ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'])assert.ok(p.attributes[attr]>=0);
   const a=body.accessors[p.attributes.POSITION];
   assert.ok(a.count===body.accessors[p.attributes.JOINTS_0].count);
   assert.ok(a.count>2);
   return sum+body.accessors[p.indices].count/3;
 },0);
 assert.ok(triangles>1500);
 // Independent byte-level contract: references alone cannot detect corrupt index/weight/time buffers.
 const binStart=chunkOffset+8;
 const size={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4};
 const components={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT2:4,MAT3:9,MAT4:16};
 function values(index){
  const a=body.accessors[index];assert.ok(a,'missing accessor '+index);
  assert.ok(!a.sparse,'no sparse pilot accessors');
  const viewInfo=body.bufferViews[a.bufferView];
  assert.ok(viewInfo,'missing bufferView');
  const unit=size[a.componentType],n=components[a.type];
  assert.ok(unit&&n&&Number.isInteger(a.count)&&a.count>0,'bad accessor metadata');
  const stride=viewInfo.byteStride||unit*n;
  const off=(viewInfo.byteOffset||0)+(a.byteOffset||0);
  assert.ok(stride>=unit*n&&off>=0,'invalid accessor layout');
  assert.ok(off+(a.count-1)*stride+unit*n<=(viewInfo.byteOffset||0)+viewInfo.byteLength,'accessor exceeds bufferView');
  const result=[];
  for(let i=0;i<a.count;i++){
   const row=[];
   for(let k=0;k<n;k++){
    const byteOffset=binStart+off+i*stride+k*unit;
    assert.ok(byteOffset+unit<=bytes.length,'accessor read out of GLB');
    const value=a.componentType===5126?dv.getFloat32(byteOffset,true):
     a.componentType===5125?dv.getUint32(byteOffset,true):
     a.componentType===5123?dv.getUint16(byteOffset,true):
     a.componentType===5122?dv.getInt16(byteOffset,true):
     a.componentType===5121?dv.getUint8(byteOffset):dv.getInt8(byteOffset);
    assert.ok(Number.isFinite(value),'nonfinite component');
    row.push(value);
   }
   result.push(row);
  }
  return result;
 }
 const skin=body.skins[0];
 for(const [index,node] of body.nodes.entries())if(node.skin!==undefined)assert.ok(body.scenes[body.scene].nodes.includes(index),'skinned mesh must be a scene root');
 assert.ok(skin.joints.every(i=>Number.isInteger(i)&&i>=0&&i<body.nodes.length),'invalid joint node');
 assert.equal(body.accessors[skin.inverseBindMatrices].type,'MAT4');
 assert.equal(values(skin.inverseBindMatrices).length,16);
 let vertices=0;
 for(const mesh of body.meshes)for(const primitive of mesh.primitives){
  const position=values(primitive.attributes.POSITION),normal=values(primitive.attributes.NORMAL);
  const uv=values(primitive.attributes.TEXCOORD_0),joint=values(primitive.attributes.JOINTS_0);
  const weight=values(primitive.attributes.WEIGHTS_0),index=values(primitive.indices);
  assert.equal(position.length,normal.length);
  assert.ok(normal.every(row=>Math.abs(Math.hypot(...row)-1)<1e-4),'non-unit surface normal');
  assert.equal(position.length,uv.length);
  assert.equal(position.length,joint.length);
  assert.equal(position.length,weight.length);
  assert.ok(joint.every(row=>row.every(n=>Number.isInteger(n)&&n>=0&&n<16)),'bad vertex joint index');
  assert.ok(weight.every(row=>Math.abs(row.reduce((s,n)=>s+n,0)-1)<1e-4),'unnormalized skin weights');
  assert.ok(index.length%3===0&&index.every(row=>row[0]<position.length),'triangle index out of bounds');
  assert.ok(Number.isInteger(primitive.material)&&primitive.material>=0&&primitive.material<body.materials.length,'invalid material slot');
  vertices+=position.length;
 }
 for(const animation of body.animations){
  assert.ok(animation.channels.length>0,'empty animation clip');
  for(const ch of animation.channels)assert.ok(ch.sampler<animation.samplers.length&&ch.target.node<body.nodes.length,'invalid animation channel');
  for(const [samplerIndex,sampler] of animation.samplers.entries()){
   const times=values(sampler.input).map(v=>v[0]),samples=values(sampler.output);
   assert.ok(times.length>1&&times.every((t,i)=>t>=0&&(i===0||t>times[i-1])),'non-monotonic clip times');
   assert.equal(samples.length,times.length);
   const paths=animation.channels.filter(ch=>ch.sampler===samplerIndex).map(ch=>ch.target.path);
   for(const path of paths){
    if(path==='rotation')assert.ok(samples.every(q=>q.length===4&&Math.abs(q.reduce((s,n)=>s+n*n,0)-1)<0.005),'invalid rotation quaternion');
    else assert.ok(['translation','scale'].includes(path)&&samples.every(v=>v.length===3),'invalid transform animation');
   }
  }
 }
 assert.ok(vertices>1000,'pilot has no meaningful geometry');

 for(const view of body.bufferViews)assert.ok(view.byteOffset+view.byteLength<=binaryLength);
 assert.equal(body.extras.conceptId,data.conceptId);
 assert.equal(Boolean(body.extras.mini),item.variant==='mini');
 characteristics.push({id:item.id,size:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex'),vertices,triangles,joints:skin.joints.length,clips:body.animations.map(a=>a.name),structureChecks:'pass'});
}
assert.notEqual(characteristics[0].size,characteristics[1].size);
console.log('OK: Two distinct, skinned 3D pilot GLBs with 16 bones, material surfaces and Idle/Walk/Run. Not GPU-approved.');
console.log(characteristics);

mkdirSync('build',{recursive:true});
writeFileSync('build/nexus-scout-binary-audit.json',JSON.stringify({
 schemaVersion:1,passed:true,records:characteristics,
 scope:'Targeted binary GLB contract; NOT official Khronos, Blender, WebGL2, Android or game-ready approval'
},null,2)+'\n');

import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {REGION_DEFINITIONS,regionId,terrainHeight,regionObstacles,moveRegionPlayer} from '../client/logic/regionTerrain.mjs';
test('seven new deterministic landscapes reject inherited region IDs',()=>{
 assert.equal(Object.keys(REGION_DEFINITIONS).length,8);
 for(const id of ['__proto__','constructor','unknown',null])assert.equal(regionId(id),'auralis');
 const signatures=new Set();
 for(const id of Object.keys(REGION_DEFINITIONS)){
  if(id==='auralis')continue; // Auralis retains its original quest terrain renderer.
  const values=[[0,0],[11,-8],[35,0],[80,40]].map(([x,z])=>terrainHeight(id,x,z));
  assert.ok(values.every(Number.isFinite));
  assert.deepEqual(values,[[0,0],[11,-8],[35,0],[80,40]].map(([x,z])=>terrainHeight(id,x,z)));
  signatures.add(JSON.stringify(values));
 }
 assert.equal(signatures.size,7);
});
test('walking respects frame limits, world bounds, obstacles and the coastline',()=>{
 for(const id of Object.keys(REGION_DEFINITIONS)){
  assert.deepEqual(moveRegionPlayer(id,{x:0,z:0},{x:0,z:0},.05),{x:0,z:0});
  assert.ok(Math.hypot(...Object.values(moveRegionPlayer(id,{x:0,z:0},{x:1,z:1},50)))<=.166);
  let p={x:0,z:0};
  for(let i=0;i<1500;i++)p=moveRegionPlayer(id,p,{x:1,z:.3,sprint:true},.05);
  assert.ok(Math.abs(p.x)<=24&&Math.abs(p.z)<=24);
  const o=regionObstacles(id)[0],r=o.radius+.42;
  const start={x:o.x-r-.01,z:o.z};
  assert.deepEqual(moveRegionPlayer(id,start,{x:1,z:0},.05),start);
  if(id==='tideglass')assert.ok(terrainHeight(id,p.x,p.z)>=REGION_DEFINITIONS[id].water+.12);
 }
});
test('21 photographic source files have matching license and SHA256 evidence',()=>{
 const manifest=JSON.parse(readFileSync('assets/textures/physical/manifest.json'));
 assert.equal(manifest.license,'CC0-1.0');assert.equal(Object.keys(manifest.assets).length,7);
 let count=0;
 for(const asset of Object.values(manifest.assets))for(const channel of ['diff','nor_gl','rough']){
  const file=asset.files[channel],bytes=readFileSync(file.path);count++;
  assert.match(asset.source,/^https:\/\/polyhaven.com\/a\//);
  assert.equal(bytes.readUInt16BE(0),0xffd8);
  assert.equal(createHash('sha256').update(bytes).digest('hex'),file.sha256,file.path);
 }
 assert.equal(count,21);
});

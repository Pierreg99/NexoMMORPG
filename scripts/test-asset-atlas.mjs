import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,existsSync} from 'node:fs';
import {Script} from 'node:vm';
const data=JSON.parse(readFileSync('data/world-regions.json','utf8'));
const catalog=JSON.parse(readFileSync('assets/models/catalog.json','utf8'));
const pilots=JSON.parse(readFileSync('data/character-pilot-models.json','utf8'));
const page=readFileSync('client/asset-atlas.html','utf8');
const js=readFileSync('client/asset-atlas.mjs','utf8');
test('world map has eight unique regions with concept sheets and valid markers',()=>{
 assert.equal(data.regions.length,8);
 assert.equal(new Set(data.regions.map(r=>r.id)).size,8);
 for(const r of data.regions){
  assert.ok(r.pin.x>0&&r.pin.x<1200&&r.pin.y>0&&r.pin.y<720);
  assert.ok(/^#[0-9a-f]{6}$/i.test(r.color));
  assert.ok(existsSync(r.conceptSheet),r.conceptSheet);
 }
 assert.equal(data.regions.filter(r=>r.stage==='3D-Erkundung').length,7);
 assert.equal(data.regions.find(r=>r.id==='auralis').stage,'3D-Startgebiet');
 assert.ok(existsSync(data.worldMap));
});
test('asset catalogue references remain factual and local',()=>{
 assert.deepEqual(catalog.assets.map(m=>m.id).sort(),JSON.parse(readFileSync('tools/blender/models.json','utf8')).models.map(m=>m.id).sort());
 assert.equal(pilots.assets.length,2);
 for(const asset of [...catalog.assets,...pilots.assets]){
  assert.ok(existsSync(asset.file),asset.file);
  if(asset.preview)assert.ok(existsSync(asset.preview),asset.preview);
 }
 assert.ok(pilots.assets.every(a=>a.modelStatus==='3d-pilot-not-game-ready'));
});
test('browser script parses and page navigation is accessible',()=>{
 new Script(js,{filename:'asset-atlas.mjs'});
 assert.match(page,/id="world-map"/);
 assert.match(page,/id="asset-gallery"/);
 assert.match(page,/aria-label="Weltregionen"/);
 assert.match(page,/asset-atlas\.mjs/);
 assert.match(js,/setAttribute\('aria-pressed'/);
 assert.doesNotMatch(js, /innerHTML\s*=/);
});

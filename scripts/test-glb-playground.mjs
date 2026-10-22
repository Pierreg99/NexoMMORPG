import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
test('GLB playground includes real catalog-backed loading and input controls',()=>{
 const html=readFileSync('client/play-glb.html','utf8');
 for(const id of ['hero','dragon','status','questText','interact'])assert.ok(html.includes('id="'+id+'"'));
 assert.match(html,/GLTFLoader/);
 assert.match(html,/AnimationMixer/);
 assert.match(html,/assets\/models\/catalog\.json/);
 assert.match(html,/data-key="KeyW"/);
 assert.match(html,/await Promise\.all/);
});
test('real model catalog contains a playable avatar and dragon',()=>{
 const c=JSON.parse(readFileSync('assets/models/catalog.json','utf8'));
 assert.ok(c.assets.some(a=>a.category==='avatar'&&a.id==='nexo-explorer-01'));
 assert.ok(c.assets.some(a=>a.category==='creature'&&a.id==='neralyth'));
});

test('two unique rigged pilot GLBs are selectable from a safe data manifest',()=>{
 const c=JSON.parse(readFileSync('data/character-pilot-models.json','utf8'));
 assert.equal(c.assets.length,2);
 assert.deepEqual(c.assets.map(x=>x.variant),['full','mini']);
 assert.ok(c.assets.every(x=>x.category==='avatar'&&x.modelStatus==='3d-pilot-not-game-ready'));
 assert.ok(c.assets.every(x=>x.file.startsWith('assets/characters/pilot/')));
 const html=readFileSync('client/play-glb.html','utf8');
 assert.match(html,/character-pilot-models\.json/);
 assert.match(html,/nexus-scout-full-pilot/);
 assert.match(html,/characters\\\/pilot/);
});

test('pilot QA exposes genuine GLTF runtime diagnostics and disposes discarded loads',()=>{
 const html=readFileSync('client/play-glb.html','utf8');
 assert.match(html,/__nexoPilotQa/);
 assert.match(html,/skeleton\.dispose\(\)/);
 assert.match(html,/dispose\(\{root:gltf\.scene\}\)/);
 assert.match(html,/assetId:id/);
 const validator=readFileSync('tools/validate/validate-pilot.mjs','utf8');
 assert.match(validator,/row\.errors\|\|row\.warnings/);
});

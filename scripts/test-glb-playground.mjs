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

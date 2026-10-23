// Real-browser smoke of Nexus Scout pilots. Requires visible Chrome + hardware WebGL2 for acceptance.
// Run: CHROME_PATH=/path/to/chrome node tools/validate/pilot-browser-smoke.mjs --shots build/pilot-shots
// --headless is diagnostic ONLY; headless/software rendering does not prove real-device GPU readiness.
import assert from 'node:assert/strict';
import {createServer} from 'node:http';
import {readFileSync,existsSync,mkdirSync,writeFileSync} from 'node:fs';
import {resolve,join,extname,sep} from 'node:path';
import {fileURLToPath} from 'node:url';
import puppeteer from 'puppeteer-core';

const repo=resolve(fileURLToPath(new URL('../../',import.meta.url)));
const args=process.argv.slice(2),option=(name,defaultValue)=>args.includes(name)?args[args.indexOf(name)+1]:defaultValue;
const shots=option('--shots','build/pilot-shots'),headless=args.includes('--headless');
const out=resolve(repo,'build/pilot-browser-report.json');
const types={'.html':'text/html; charset=utf-8','.css':'text/css','.jpg':'image/jpeg','.mjs':'text/javascript','.js':'text/javascript','.json':'application/json','.glb':'model/gltf-binary','.svg':'image/svg+xml'};
const records=[],errors=[];
const server=createServer((req,res)=>{
 try{
  const u=new URL(req.url,'http://localhost'),p=resolve(repo,'.'+decodeURIComponent(u.pathname));
  if(p!==repo&&!p.startsWith(repo+sep)){res.writeHead(403);res.end();return;}
  if(u.pathname==='/favicon.ico'){res.writeHead(204);res.end();return;}
  if(!existsSync(p)){res.writeHead(404);res.end();return;}
  res.writeHead(200,{'Content-Type':types[extname(p)]||'application/octet-stream','Cache-Control':'no-store'});
  res.end(readFileSync(p));
 }catch(e){res.writeHead(400);res.end(String(e));}
});
let browser;
try{
 await new Promise((ok,fail)=>{server.once('error',fail);server.listen(0,'127.0.0.1',ok);});
 browser=await puppeteer.launch({executablePath:process.env.CHROME_PATH||'/usr/bin/google-chrome',headless:headless?'new':false,args:['--no-first-run','--no-default-browser-check']});
 const page=await browser.newPage();
 await page.setViewport({width:1280,height:800,deviceScaleFactor:1});
 page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
 page.on('pageerror',e=>errors.push(String(e)));
 page.on('requestfailed',r=>errors.push(r.url()+': '+r.failure()?.errorText));
 const url='http://127.0.0.1:'+server.address().port+'/client/play-glb.html?qa=1&avatar=nexus-scout-full-pilot&dragon=neralyth';
 await page.goto(url,{waitUntil:'load',timeout:60000});
 async function ready(id){
  await page.waitForFunction(id=>{const q=window.__nexoPilotQa?.();return q?.loaded==='ready'&&q.hero?.assetId===id;},{timeout:60000},id);
  const snapshot=await page.evaluate(()=>window.__nexoPilotQa());
  assert.equal(snapshot.webgl2,true);
  assert.ok(snapshot.hero.skinnedMeshes>=1,'expected real SkinnedMesh; not a fallback');
  assert.equal(snapshot.hero.joints,16,'expected all 16 joints');
  assert.deepEqual(snapshot.hero.clips,['Idle','Walk','Run']);
  assert.equal(snapshot.hero.clip,'Idle');
  assert.equal(snapshot.dragon.fallback,false);
  assert.deepEqual(errors,[],'browser console/page/request errors');
  return snapshot;
 }
 mkdirSync(resolve(repo,shots),{recursive:true});
 for(const id of ['nexus-scout-full-pilot','nexus-scout-mini-pilot']){
  if(id==='nexus-scout-mini-pilot')await page.select('#hero',id);
  const before=await ready(id);
  // Selecting an avatar may focus <select>; movement keys are intentionally ignored there.
  await page.evaluate(()=>document.activeElement?.blur());
  await page.keyboard.down('w');
  await page.waitForFunction(()=>window.__nexoPilotQa?.().hero?.clip==='Walk',{timeout:10000});
  await page.keyboard.down('Shift');
  await page.waitForFunction(()=>window.__nexoPilotQa?.().hero?.clip==='Run',{timeout:10000});
  await page.keyboard.up('Shift');
  await page.keyboard.up('w');
  await page.waitForFunction(()=>window.__nexoPilotQa?.().hero?.clip==='Idle',{timeout:10000});
  const after=await page.evaluate(()=>window.__nexoPilotQa());
  await page.screenshot({path:resolve(repo,shots,id+'.png')});
  records.push({id,gpu:after.gpu,webgl2:after.webgl2,clips:after.hero.clips,joints:after.hero.joints,
    skinnedMeshes:after.hero.skinnedMeshes,initialMemory:before.resources,afterMemory:after.resources,
    screenshot:join(shots,id+'.png')});
 }
 const initial=await page.evaluate(()=>window.__nexoPilotQa().resources);
 for(let i=0;i<20;i++){
  const id=i%2===0?'nexus-scout-full-pilot':'nexus-scout-mini-pilot';
  await page.select('#hero',id);
  await ready(id);
 }
 const final=await page.evaluate(()=>window.__nexoPilotQa().resources);
 // Counts are renderer allocations, not GPU VRAM. Generous guard; always inspect traces manually.
 assert.ok(final.geometries<=initial.geometries+5,'geometry count grew unexpectedly');
 assert.ok(final.textures<=initial.textures+5,'texture count grew unexpectedly');
 assert.deepEqual(errors,[],'browser console/page/request errors');
 const hardwareRenderer=records[0]?.gpu.renderer||'unavailable';
 const gpuUnverified=!hardwareRenderer||hardwareRenderer==='unavailable'||/swiftshader|llvmpipe|software/i.test(hardwareRenderer)||headless;
 const result={status:'smoke-pass',acceptance:'not-game-ready',headless,gpuUnverified,renderer:hardwareRenderer,records,switches:20,resourceCounts:{initial,final},errors};
 mkdirSync(resolve(repo,'build'),{recursive:true});writeFileSync(out,JSON.stringify(result,null,2)+'\n');
 console.log(JSON.stringify(result,null,2));
 if(gpuUnverified)console.warn('GPU hardware not certified by this run; require headed hardware/browser evidence.');
}catch(e){
 const failure={status:'smoke-fail',acceptance:'not-game-ready',headless,error:String(e),errors,records};
 mkdirSync(resolve(repo,'build'),{recursive:true});writeFileSync(out,JSON.stringify(failure,null,2)+'\n');
 console.error(e);process.exitCode=1;
}finally{if(browser)await browser.close();await new Promise(ok=>server.close(ok));}

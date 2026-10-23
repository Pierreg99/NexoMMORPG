// Actual local WebGL renders. SwiftShader evidence does not certify physical GPU/mobile performance.
import assert from 'node:assert/strict';
import {createServer} from 'node:http';
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {resolve,extname,sep} from 'node:path';
import {fileURLToPath} from 'node:url';
import puppeteer from 'puppeteer-core';
import {REGION_DEFINITIONS,terrainHeight} from '../../client/logic/regionTerrain.mjs';
import {createAuralisState,serializeAuralisSave} from '../../client/logic/auralisSlice.mjs';
const root=fileURLToPath(new URL('../../',import.meta.url));
const report={status:'running',hardwareAcceptance:'unverified',regions:[],errors:[],externalRequests:[]};
const protectedSave=serializeAuralisSave({...createAuralisState(),quest:{accepted:true,completed:false}});
const out=resolve(root,'build/physical');mkdirSync(out,{recursive:true});
const types={'.html':'text/html','.css':'text/css','.mjs':'text/javascript','.js':'text/javascript','.json':'application/json','.glb':'model/gltf-binary','.jpg':'image/jpeg'};
const server=createServer((req,res)=>{try{const path=resolve(root,'.'+decodeURIComponent(new URL(req.url,'http://localhost').pathname));if(!path.startsWith(resolve(root)+sep)){res.writeHead(403).end();return;}res.writeHead(200,{'Content-Type':types[extname(path)]||'application/octet-stream'});res.end(readFileSync(path));}catch{res.writeHead(404).end();}});
let browser;
try{
 await new Promise((ok,no)=>{server.once('error',no);server.listen(0,'127.0.0.1',ok);});
 const origin='http://127.0.0.1:'+server.address().port;
 browser=await puppeteer.launch({executablePath:process.env.CHROME_PATH||'/usr/bin/chromium',headless:true,args:['--enable-unsafe-swiftshader',...(process.env.NEXO_CHROME_NO_SANDBOX==='1'?['--no-sandbox']:[])],protocolTimeout:240000});
 for(const id of Object.keys(REGION_DEFINITIONS)){
  const page=await browser.newPage();await page.setViewport({width:960,height:600});
  page.on('pageerror',e=>report.errors.push({region:id,message:String(e)}));
  page.on('console',m=>{if(m.type()==='error')report.errors.push({region:id,message:m.text()});});
  await page.setRequestInterception(true);page.on('request',r=>{if(r.url().startsWith(origin+'/')||r.url().startsWith('data:')||r.url().startsWith('blob:'))r.continue();else{report.externalRequests.push(r.url());r.abort();}});
  await page.evaluateOnNewDocument(seed=>localStorage.setItem('nexo-auralis-solo-v1',seed),protectedSave);
  const full=process.argv.includes('--full')?'&effects=full&quality=balanced':'&quality=performance';
  await page.goto(origin+'/client/play-glb.html?qa=1&capture=1&region='+id+full,{waitUntil:'load',timeout:180000});
  await page.waitForFunction(()=>{const q=window.__nexoPilotQa?.();return q?.loaded==='ready'&&q.graphics.texturesReady&&q.renderPaused;},{timeout:240000});
  const state=await page.evaluate(()=>window.__nexoPilotQa());
  assert.equal(state.region,id);assert.equal(state.hero.fallback,false);assert.equal(state.dragon.fallback,false);
  assert.ok(state.hero.skinnedMeshes>=7);assert.ok(state.hero.surfaceMaterials>=9);assert.deepEqual(state.graphics.textureFailures,[]);
  if(id!=='auralis'){
   assert.ok(Math.abs(state.gameplay.height-terrainHeight(id,state.gameplay.position.x,state.gameplay.position.z))<1e-5);
   assert.equal(await page.evaluate(()=>localStorage.getItem('nexo-auralis-solo-v1')),protectedSave);
   assert.equal(await page.$eval('#resetProgress',e=>getComputedStyle(e).display),'none');
  }
  if(process.argv.includes('--screenshots'))await page.screenshot({path:resolve(out,id+'.png')});
  if(process.argv.includes('--movement')&&id==='tideglass'){
   await page.keyboard.down('w');await page.evaluate(()=>window.__nexoPilotQa.resume());
   await page.waitForFunction(z=>window.__nexoPilotQa().gameplay.position.z<z-.1,{timeout:90000},state.gameplay.position.z);
   await page.keyboard.up('w');await page.evaluate(()=>window.__nexoPilotQa.freezeFrame());
   await page.waitForFunction(()=>window.__nexoPilotQa().renderPaused,{timeout:90000});
   const walked=await page.evaluate(()=>window.__nexoPilotQa());
   assert.ok(Math.abs(walked.gameplay.height-terrainHeight(id,walked.gameplay.position.x,walked.gameplay.position.z))<1e-5);
   assert.equal(await page.evaluate(()=>localStorage.getItem('nexo-auralis-solo-v1')),protectedSave);
   report.movement={before:state.gameplay,after:walked.gameplay,protectedSave:true};
  }
  report.regions.push(state);console.log('PASS '+id+' actual frame; models, textures, shader compile, height and isolated save');
  await page.close();
 }
 assert.deepEqual(report.errors,[]);assert.deepEqual(report.externalRequests,[]);report.status='physical-browser-pass';
}catch(e){report.status='physical-browser-fail';report.error=String(e);process.exitCode=1;}
finally{await browser?.close();await new Promise(ok=>server.close(ok));writeFileSync(resolve(out,'report.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify({status:report.status,error:report.error,errors:report.errors},null,2));}

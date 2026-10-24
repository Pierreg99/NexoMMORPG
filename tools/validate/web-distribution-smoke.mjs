// Serve only built distributions, including a nested Pages-style prefix.
// Actual Chromium/SwiftShader evidence; this is not a physical Android-device test.
import assert from 'node:assert/strict';
import {createServer} from 'node:http';
import {createHash} from 'node:crypto';
import {existsSync,mkdirSync,readFileSync,statSync,writeFileSync} from 'node:fs';
import {extname,resolve,sep} from 'node:path';
import {fileURLToPath} from 'node:url';
import puppeteer from 'puppeteer-core';
import {AURALIS_SAVE_KEY,createAuralisState,serializeAuralisSave} from '../../client/logic/auralisSlice.mjs';

const root=fileURLToPath(new URL('../../',import.meta.url));
const get=(flag,fallback)=>{const i=process.argv.indexOf(flag);return i<0?fallback:process.argv[i+1];};
const play=resolve(root,get('--play','build/web')),full=resolve(root,get('--full','build/web-full'));
const launcherOnly=process.argv.includes('--launcher-only');
const out=resolve(root,'build/web-qa');mkdirSync(out,{recursive:true});
const report={status:'running',scope:'Built static MJS distributions with nested hosting, actual Chromium WebGL, no external runtime resources. Physical tablet/install/offline acceptance is separate.',checks:[],regions:[],errors:[],requestsFailed:[],externalRequests:[]};
const types={'.html':'text/html','.js':'text/javascript','.mjs':'text/javascript','.css':'text/css','.json':'application/json','.webmanifest':'application/manifest+json','.jpg':'image/jpeg','.png':'image/png','.svg':'image/svg+xml','.glb':'model/gltf-binary'};
function artifact(directory){
 const manifest=JSON.parse(readFileSync(resolve(directory,'asset-manifest.json'),'utf8'));
 for(const file of manifest.files){
  const data=readFileSync(resolve(directory,file.path));assert.equal(data.length,file.bytes,file.path);assert.equal(createHash('sha256').update(data).digest('hex'),file.sha256,file.path);
 }
 assert.deepEqual(manifest.browserRegions,['auralis','frostspire','emberforge','tideglass','verdant','umbral','sunscar','celestial']);
 return manifest;
}
const playManifest=artifact(play),fullManifest=artifact(full);
assert.equal(fullManifest.models,42);assert.ok(playManifest.models<fullManifest.models);
report.checks.push('all artifact hashes match; full42 catalog and smaller playable distribution');
const server=createServer((req,res)=>{
 try{
  const pathname=decodeURIComponent(new URL(req.url,'http://localhost').pathname);
  const prefix=pathname.startsWith('/nexo/')?'/nexo/':pathname.startsWith('/full/')?'/full/':null;
  if(!prefix){res.writeHead(404).end();return;}
  const base=prefix==='/nexo/'?play:full;
  let path=resolve(base,pathname.slice(prefix.length));
  if(path!==base&&!path.startsWith(base+sep)){res.writeHead(403).end();return;}
  if(statSync(path).isDirectory())path=resolve(path,'index.html');
  const data=readFileSync(path);res.writeHead(200,{'Content-Type':types[extname(path)]||'application/octet-stream','Cache-Control':'no-store'});res.end(data);
 }catch{res.writeHead(404).end();}
});
let browser;
try{
 await new Promise((ok,no)=>{server.once('error',no);server.listen(0,'127.0.0.1',ok);});
 const origin='http://127.0.0.1:'+server.address().port;
 browser=await puppeteer.launch({executablePath:process.env.CHROME_PATH||'/usr/bin/chromium',headless:true,args:['--enable-unsafe-swiftshader',...(process.env.NEXO_CHROME_NO_SANDBOX==='1'?['--no-sandbox']:[])],protocolTimeout:240000});
 async function pageFor(viewport={width:960,height:600}){
  const page=await browser.newPage();await page.setViewport(viewport);
  page.on('pageerror',error=>report.errors.push({page:page.url(),message:String(error)}));
  page.on('console',message=>{if(message.type()==='error')report.errors.push({page:page.url(),message:message.text()});});
  page.on('response',response=>{if(response.status()>=400)report.requestsFailed.push({url:response.url(),status:response.status()});});
  await page.setRequestInterception(true);page.on('request',request=>{
   if(request.url().startsWith(origin+'/')||/^(data:|blob:)/.test(request.url()))request.continue();
   else{report.externalRequests.push(request.url());request.abort();}
  });return page;
 }
 const launcher=await pageFor({width:1365,height:900});
 await launcher.goto(origin+'/nexo/',{waitUntil:'networkidle0'});
 await launcher.waitForFunction(()=>document.querySelectorAll('#region option').length===8);
 assert.ok(launcher.url().startsWith(origin+'/nexo/client/quick/'));
 assert.equal(await launcher.$$eval('#avatar option',elements=>elements.length),4);
 assert.equal(await launcher.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),true);
 const client=await launcher.createCDPSession();const manifest=await client.send('Page.getAppManifest');
 assert.deepEqual(manifest.errors,[]);
 const pwa=JSON.parse(manifest.data);assert.equal(new URL(pwa.scope,manifest.url).href,origin+'/nexo/');
 assert.ok(new URL(pwa.start_url,manifest.url).href.startsWith(origin+'/nexo/client/quick/'));
 assert.equal(pwa.display,'standalone');
 await launcher.screenshot({path:resolve(out,'launcher-desktop.png')});
 await launcher.setViewport({width:412,height:844,isMobile:true,hasTouch:true});
 assert.equal(await launcher.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),true);
 await launcher.screenshot({path:resolve(out,'launcher-phone.png')});
 await launcher.select('#region','tideglass');await launcher.select('#avatar','nexus-scout-mini-pilot');await launcher.select('#quality','performance');
 await Promise.all([launcher.waitForNavigation({waitUntil:'load',timeout:120000}),launcher.click('button[type=submit]')]);
 const launchURL=new URL(launcher.url());assert.equal(launchURL.pathname,'/nexo/client/play-glb.html');assert.equal(launchURL.searchParams.get('region'),'tideglass');assert.equal(launchURL.searchParams.get('avatar'),'nexus-scout-mini-pilot');assert.equal(launchURL.searchParams.get('quality'),'performance');
 await launcher.close();report.checks.push('responsive launcher, four avatars, form launch and nested PWA manifest scope');

 if(!launcherOnly){
 const saved=serializeAuralisSave({...createAuralisState(),position:{x:3,z:-8}});
 for(const id of playManifest.browserRegions){
  const page=await pageFor(id==='auralis'?{width:960,height:600,isMobile:true,hasTouch:true}:undefined);
  await page.evaluateOnNewDocument((key,value)=>{
   if(!sessionStorage.getItem('nexo-built-web-qa-seeded')){
    localStorage.setItem(key,value);sessionStorage.setItem('nexo-built-web-qa-seeded','1');
   }
  },AURALIS_SAVE_KEY,saved);
  await page.goto(origin+'/nexo/client/play-glb.html?qa=1&capture=1&quality=performance&region='+id,{waitUntil:'load',timeout:180000});
  await page.waitForFunction(()=>{const qa=window.__nexoPilotQa?.();return qa?.loaded==='ready'&&qa.graphics.texturesReady&&qa.renderPaused;},{timeout:240000});
  const qa=await page.evaluate(()=>window.__nexoPilotQa());
  assert.equal(qa.region,id);assert.equal(qa.hero.fallback,false);assert.equal(qa.dragon.fallback,false);assert.deepEqual(qa.graphics.textureFailures,[]);
  if(id!=='auralis')assert.equal(await page.evaluate(key=>localStorage.getItem(key),AURALIS_SAVE_KEY),saved);
  report.regions.push({id,hero:qa.hero.assetId,dragon:qa.dragon.assetId,webgl2:qa.webgl2,gpu:qa.gpu,textureFailures:qa.graphics.textureFailures});
  console.log('PASS built play distribution region '+id);
  if(id==='auralis'){
   await page.keyboard.press('Escape');await page.keyboard.press('e');
   assert.equal((await page.evaluate(()=>window.__nexoPilotQa())).gameplay.quest.accepted,true);
   const before=(await page.evaluate(()=>window.__nexoPilotQa())).gameplay.position;
   const button=await page.$('[data-key="KeyW"]');const box=await button.boundingBox();assert.ok(box);
   await page.touchscreen.touchStart(box.x+box.width/2,box.y+box.height/2);await page.evaluate(()=>window.__nexoPilotQa.resume());
   await page.waitForFunction(z=>window.__nexoPilotQa().gameplay.position.z<z-.03,{timeout:60000},before.z);
   await page.touchscreen.touchEnd();await page.evaluate(()=>window.__nexoPilotQa.freezeFrame());
   await page.waitForFunction(()=>window.__nexoPilotQa().renderPaused,{timeout:60000});
   const after=(await page.evaluate(()=>window.__nexoPilotQa())).gameplay;
   assert.ok(after.position.z<before.z);
   await page.screenshot({path:resolve(out,'auralis-touch.png')});
   await page.reload({waitUntil:'load',timeout:180000});
   await page.waitForFunction(()=>window.__nexoPilotQa?.().loaded==='ready',{timeout:240000});
   assert.deepEqual((await page.evaluate(()=>window.__nexoPilotQa())).gameplay,after);
   report.checks.push('built Auralis quest accepted, actual touch movement and local save reload');
  }
  await page.close();
 }
 for(const model of ['nexus-scout-full-pilot','nexus-scout-mini-pilot','item-artifact','fauna-fox','fauna-bird','fauna-frog','fauna-beetle','nyxflame']){
  const page=await pageFor();
  await page.goto(origin+'/full/client/models-viewer.html?model='+model,{waitUntil:'load',timeout:180000});
  await page.waitForFunction(id=>document.body.dataset.loaded===id,{timeout:240000},model);
  const counts=await page.$eval('#modelSelect',select=>[...select.options].filter(option=>option.value).length);assert.equal(counts,42);
  if(model==='item-artifact')assert.ok(await page.$$eval('#clipSelect option',options=>options.some(option=>option.value==='Spin')));
  await page.close();
 }
 report.checks.push('full distribution42-model viewer with Full/Mini, animated artifact, all four refined fauna and phoenix loaded');
 }
 assert.deepEqual(report.errors,[]);assert.deepEqual(report.requestsFailed,[]);assert.deepEqual(report.externalRequests,[]);
 report.status=launcherOnly?'built-web-launcher-pass':'built-web-browser-pass';
}catch(error){report.status='built-web-browser-fail';report.error=String(error);process.exitCode=1;}
finally{await browser?.close();await new Promise(ok=>server.close(ok));writeFileSync(resolve(out,launcherOnly?'launcher-report.json':'report.json'),JSON.stringify(report,null,2)+'\n');console.log(JSON.stringify({status:report.status,error:report.error,checks:report.checks,errors:report.errors,requestsFailed:report.requestsFailed},null,2));}

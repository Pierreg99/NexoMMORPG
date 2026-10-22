import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {inflateSync} from 'node:zlib';
const data=JSON.parse(readFileSync('assets/characters/previews/png/manifest.json','utf8'));
assert.equal(data.entries.length,100);
assert.equal(data.atlas.columns,10);
assert.equal(data.atlas.rows,10);
for(const [i,e] of data.entries.entries()){
 assert.equal(e.index,i);
 assert.equal(e.x,(i%10)*72);
 assert.equal(e.y,Math.floor(i/10)*82);
}
function parsePNG(path,width,height,colorType=3){
 const b=readFileSync(path);
 assert.equal(b.subarray(0,8).toString('hex'),'89504e470d0a1a0a');
 let off=8,actualW=0,actualH=0,idat=[];
 while(off<b.length){
  const n=b.readUInt32BE(off),type=b.toString('ascii',off+4,off+8),chunk=b.subarray(off+8,off+8+n);
  assert.ok(off+12+n<=b.length,'truncated PNG chunk');
  if(type==='IHDR'){actualW=chunk.readUInt32BE(0);actualH=chunk.readUInt32BE(4);assert.equal(chunk[9],colorType,'PNG color type')}
  if(type==='IDAT')idat.push(chunk);
  off+=12+n;
  if(type==='IEND')break;
 }
 assert.equal(actualW,width);assert.equal(actualH,height);assert.equal(off,b.length);
 const raw=inflateSync(Buffer.concat(idat));
 const stride=colorType===3?Math.ceil(width/2):width*3;
 assert.equal(raw.length,height*(1+stride),'PNG decompressed scanlines');
 for(let i=0;i<height;i++)assert.equal(raw[i*(1+stride)],0,'unexpected PNG filter');
 console.log(path,actualW+'x'+actualH,b.length+' bytes');
}
parsePNG(data.atlas.full.path,720,820);
parsePNG(data.atlas.mini.path,720,820);
for(const name of data.blockoutIllustrations)parsePNG(name,96,160);
console.log('PNG structural checks passed. These are 2D previews, not 3D render validation.');

const glbPreviews=JSON.parse(readFileSync('assets/models/previews/png/manifest.json','utf8'));
assert.equal(glbPreviews.models.length,12,'expected ten GLB models plus two blockout renders');
for(const entry of glbPreviews.models)parsePNG(entry.png,320,320,2);
console.log('12 actual GLB mesh PNG thumbnails structurally checked (not a render quality or animation test)');
